-- fuzzy_corrector.lua
-- 模糊音错音括号注音 + 精确拼音优先 + 常用字词优先 / 生僻字沉底 智能排序滤镜
--
-- 核心功能：
--   1. 兼容并复用雾凇原生 corrector.lua 的 200+ 易错词带声调纠错表；
--   2. 实时比对用户实际输入拼音与词典标准读音，触发模糊音/错音时自动用括号标注打错部分
--      （如输入 cen -> 陈 (chen)、层 (ceng)；输入 zidao -> 知道 知(zhi)）；
--   3. 基于《通用规范汉字表》8105.dict.yaml 的 25 亿语料真实字频区分常用字与生僻字：
--      - 正常规范汉字：在 8105 字表中且字频 >= 100（约 6,419 字，完整覆盖常用字与「么/圳/虑/滤」等构词字）
--      - 生僻字：字频 < 100 或仅存于 41448 扩展大字表中的罕见汉字（自动沉底）
--   4. 对前 120 个候选（约 17 页）按「拼音覆盖长度降序 -> 4 级黄金阶梯 -> 原始引擎顺序」稳定重排：
--      1 级：精确拼音（含合法简拼缩写）+ 全正常常用汉字（同级内完整保留雾凇词频与万象语法模型排序）
--      2 级：模糊音纠错 + 全正常常用汉字（排在精确拼音之后，绝不抢占精确词首位）
--      3 级：精确拼音 + 含生僻字（自动沉底）
--      4 级：模糊音纠错 + 含生僻字（彻底沉底）

local ok_base, base_corrector = pcall(require, "corrector")
local M = {}

-------------------------------------------------------------------------------
-- 配置常量
-------------------------------------------------------------------------------
local CONFIG = {
    COMMON_WEIGHT = 100,   -- 规范常用汉字字频阈值（约 6,419 字，避免误伤「么/圳/虑」等构词常用字）
    REORDER_WINDOW = 120,  -- 重排候选窗口大小（兼顾前排覆盖率与毫秒级零卡顿）
}

-------------------------------------------------------------------------------
-- 字频表加载（跨平台/跨盘符可移植，仅初始化读取一次）
-------------------------------------------------------------------------------
local char_weights = nil

local function load_char_weights()
    if char_weights then
        return char_weights
    end
    char_weights = {}

    local candidates = {}
    if rime_api and rime_api.get_user_data_dir then
        local user_dir = rime_api.get_user_data_dir()
        if user_dir and user_dir ~= "" then
            candidates[#candidates + 1] = user_dir .. "/cn_dicts/8105.dict.yaml"
        end
    end
    candidates[#candidates + 1] = "cn_dicts/8105.dict.yaml"

    local f = nil
    for _, path in ipairs(candidates) do
        f = io.open(path, "r")
        if f then
            break
        end
    end
    if not f then
        return char_weights
    end

    local in_body = false
    for line in f:lines() do
        if not in_body then
            if line:match("^%.%.%.%s*$") then
                in_body = true
            end
        else
            local ch, w = line:match("^([^\t#]+)\t[a-z]+\t(%d+)")
            if ch and w then
                local wn = tonumber(w) or 0
                local prev = char_weights[ch]
                if not prev or wn > prev then
                    char_weights[ch] = wn
                end
            end
        end
    end
    f:close()
    return char_weights
end

-------------------------------------------------------------------------------
-- 文本、字频与拼音比对工具
-------------------------------------------------------------------------------
local function split_syllables(str)
    local t = {}
    if not str then
        return t
    end
    for w in str:gmatch("[^%s']+") do
        t[#t + 1] = w
    end
    return t
end

local function utf8_chars(str)
    local t = {}
    if not str or str == "" then
        return t
    end
    local ok = pcall(function()
        for _, code in utf8.codes(str) do
            t[#t + 1] = utf8.char(code)
        end
    end)
    if not ok then
        return {}
    end
    return t
end

local function is_cjk_codepoint(cp)
    return (cp >= 0x4E00 and cp <= 0x9FFF)
        or (cp >= 0x3400 and cp <= 0x4DBF)
        or (cp >= 0x20000 and cp <= 0x3FFFF)
end

-- 木桶短板原则：只要词中包含任一生僻字，整词即归为含生僻字词条并沉底
local function has_rare_char(chars, weights)
    if not weights or not next(weights) then
        return false
    end
    for i = 1, #chars do
        local ch = chars[i]
        local ok, cp = pcall(utf8.codepoint, ch)
        if ok and cp and is_cjk_codepoint(cp) then
            if (weights[ch] or 0) < CONFIG.COMMON_WEIGHT then
                return true
            end
        end
    end
    return false
end

-- 合法声母简拼不算打错音（如 s -> shen、m -> me、zh -> zhong）
local function is_abbrev(usr, std)
    if #usr == 1 and std:sub(1, 1) == usr then
        return true
    end
    if (usr == "zh" or usr == "ch" or usr == "sh") and #std > 2 and std:sub(1, 2) == usr then
        return true
    end
    return false
end

-- 忽略 jqxy 后的 v/u 及 nl 后的 ue/ve 书写习惯差异
local function normalize_uv(s)
    s = s:lower()
    s = s:gsub("^([jqxy])v", "%1u")
    s = s:gsub("^([nl])ue$", "%1ve")
    return s
end

-------------------------------------------------------------------------------
-- 候选词注音与分级
-------------------------------------------------------------------------------
local function compute_tier(is_fuzzy, is_rare)
    if is_rare then
        return is_fuzzy and 4 or 3
    end
    return is_fuzzy and 2 or 1
end

local function process_candidate(cand, env, corrections, style)
    local std_raw = cand.comment and cand.comment:match("^［(.-)］$")
    if not (std_raw and #std_raw > 0) then
        -- 自定义短语、拆字等功能性候选保持原位优先
        return false, 0, 0
    end

    local std_clean = env.delimiter and std_raw:gsub(env.delimiter, " ") or std_raw
    local chars = utf8_chars(cand.text)
    local is_rare = has_rare_char(chars, env.weights)
    local is_fuzzy = false

    -- 1. 优先命中雾凇静态易错词表（带声调注音）
    local static_hit = corrections[std_clean]
    if static_hit and cand.text == static_hit.text then
        cand:get_genuine().comment = string.gsub(style, "{comment}", static_hit.comment)
        is_fuzzy = true
    else
        -- 2. 动态比对输入拼音与标准拼音，为模糊音/错音部分添加括号注音
        local usr_list = split_syllables(cand.preedit or "")
        local std_list = split_syllables(std_clean)
        local wrongs = {}

        if #usr_list > 0 and #usr_list == #std_list then
            for i = 1, #std_list do
                local u = normalize_uv(usr_list[i])
                local s = normalize_uv(std_list[i])
                if u ~= s and not is_abbrev(u, s) then
                    is_fuzzy = true
                    if #std_list == 1 then
                        wrongs[#wrongs + 1] = "(" .. std_list[i] .. ")"
                    elseif #chars == #std_list then
                        wrongs[#wrongs + 1] = chars[i] .. "(" .. std_list[i] .. ")"
                    else
                        wrongs[#wrongs + 1] = "(" .. std_list[i] .. ")"
                    end
                end
            end
        end

        if #wrongs > 0 then
            cand:get_genuine().comment = table.concat(wrongs, " ")
        elseif env.keep_comment then
            cand:get_genuine().comment = string.gsub(style, "{comment}", std_raw)
        else
            cand:get_genuine().comment = ""
        end
    end

    local span = (cand._end or 0) - (cand.start or 0)
    return true, span, compute_tier(is_fuzzy, is_rare)
end

-------------------------------------------------------------------------------
-- 窗口保序重排
-------------------------------------------------------------------------------
local function compare_items(a, b)
    if not a.sortable or not b.sortable then
        if a.sortable ~= b.sortable then
            return not a.sortable
        end
        return a.idx < b.idx
    end
    if a.span ~= b.span then
        return a.span > b.span
    end
    if a.tier ~= b.tier then
        return a.tier < b.tier
    end
    return a.idx < b.idx
end

local function flush_window(window)
    if #window == 0 then
        return
    end
    table.sort(window, compare_items)
    for i = 1, #window do
        yield(window[i].cand)
    end
end

-------------------------------------------------------------------------------
-- Filter 生命周期
-------------------------------------------------------------------------------
function M.init(env)
    local config = env.engine.schema.config
    env.keep_comment = config:get_bool("translator/keep_comments")
    local delimiter = config:get_string("speller/delimiter")
    if delimiter and #delimiter > 0 and delimiter:sub(1, 1) ~= " " then
        env.delimiter = delimiter:sub(1, 1)
    end
    env.weights = load_char_weights()
    if ok_base and base_corrector and base_corrector.init then
        base_corrector.init(env)
    end
end

function M.func(input, env)
    local corrections = (ok_base and base_corrector and base_corrector.corrections) or {}
    local style = (ok_base and base_corrector and base_corrector.style) or "{comment}"

    local window = {}
    local flushed = false
    local count = 0

    for cand in input:iter() do
        count = count + 1
        local sortable, span, tier = process_candidate(cand, env, corrections, style)
        if count <= CONFIG.REORDER_WINDOW then
            window[#window + 1] = {
                cand = cand,
                sortable = sortable,
                span = span,
                tier = tier,
                idx = count,
            }
        else
            if not flushed then
                flush_window(window)
                window = {}
                flushed = true
            end
            yield(cand)
        end
    end

    if not flushed then
        flush_window(window)
    end
end

return M
