-- smart_backspace.lua
-- 智能退格处理器（Smart Backspace Processor）
--
-- 解决问题：
--   Rime 默认 ExpressEditor 在已选定前半段中文（如「你haui」）时，按 BackSpace 会调用
--   ReopenPreviousSelection，导致前面已确认的中文被强行打回拼音（变成「nihau」）。
--
-- 优化效果：
--   - 当前存在已确认前置中文，且后续仍有未确认拼音字母时：仅删除光标前 1 个拼音字母
--     （「你haui」->「你hau」->「你ha」），前面已选中文保持不动；
--   - 仅当后续拼音全部删空（光标回到已确认位置）后再次按 BackSpace，才交回 Rime 撤回已选文字。

local K_ACCEPTED = 1
local K_NOOP = 2

local M = {}

local function get_confirmed_position(comp, seg)
    local ok, pos = pcall(function()
        return comp:toSegmentation():get_confirmed_position()
    end)
    if ok and type(pos) == "number" then
        return pos
    end
    return seg.start or 0
end

function M.func(key, env)
    -- 仅处理单独按下的 BackSpace（保留 Ctrl+BackSpace 等组合键默认行为）
    if key:release() or key:repr() ~= "BackSpace" then
        return K_NOOP
    end

    local ctx = env.engine.context
    if not ctx:is_composing() then
        return K_NOOP
    end

    local comp = ctx.composition
    if comp:empty() then
        return K_NOOP
    end

    local seg = comp:back()
    if not seg then
        return K_NOOP
    end

    local confirmed = get_confirmed_position(comp, seg)
    local caret = ctx.caret_pos

    if confirmed > 0 and caret > confirmed
        and seg.status ~= "kSelected"
        and seg.status ~= "kConfirmed"
    then
        ctx:pop_input(1)
        return K_ACCEPTED
    end

    return K_NOOP
end

return M
