-- 模拟真实输入，验证顶部居中、实时预览、确认和原视图恢复。
local a = vim.api
local function guard(fn)
  return function()
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then print(err); vim.cmd("cquit 1") end
  end
end
local function after(fn, ms) vim.defer_fn(guard(fn), ms or 250) end
local function get_view(win) return a.nvim_win_call(win, vim.fn.winsaveview) end
local function original_restored(editor, original)
  local view = get_view(editor)
  for _, key in ipairs({"lnum", "col", "topline", "leftcol", "skipcol", "topfill"}) do
    assert(view[key] == original[key], "取消后视图未恢复：" .. key .. " " .. vim.inspect(view))
  end
end
local function open(editor, cb)
  a.nvim_input(" g")
  after(function()
    local found = false
    for _, w in ipairs(a.nvim_list_wins()) do
      if a.nvim_win_get_config(w).relative ~= "" then
        local text = table.concat(a.nvim_buf_get_lines(a.nvim_win_get_buf(w), 0, -1, false), "\n")
        if text:find("跳转到行", 1, true) and text:find("", 1, true) then found = true end
      end
    end
    assert(found, "Which-key 缺少行号跳转，当前模式：" .. vim.fn.mode())
    a.nvim_input("l")
    after(function()
      local popup = a.nvim_get_current_win()
      local cfg = a.nvim_win_get_config(popup)
      assert(vim.bo.filetype == "personal_goto_line" and vim.fn.mode() == "i", "未进入行号浮窗")
      assert(cfg.relative == "editor" and cfg.row == 1 and cfg.height == 1 and math.abs(cfg.col + cfg.width / 2 - vim.o.columns / 2) <= 2, "浮窗未顶部居中")
      assert(#Snacks.picker.get({source="files"}) == 0, "不应打开文件搜索")
      assert(a.nvim_win_is_valid(editor))
      cb(popup)
    end, 350)
  end, 700)
end
vim.defer_fn(guard(function()
  vim.o.columns, vim.o.lines = 120, 35
  assert(vim.fn.maparg("<C-p>", "n") == "", "自定义 Ctrl+P 仍存在")
  assert(vim.fn.maparg("<Space>gl", "n", false, true).desc == "跳转到行")
  -- 仅在无交换文件的独立测试进程中修改缓冲区，不写入磁盘。
  local editor = a.nvim_get_current_win()
  local buf = a.nvim_get_current_buf()
  local lines = {}
  for i = 1, 250 do lines[i] = ("line %d sample"):format(i) end
  a.nvim_buf_set_lines(buf, 0, -1, false, lines)
  a.nvim_win_set_cursor(editor, { 80, 3 })
  vim.cmd("normal! zz")
  local origin = get_view(editor)
  local function at(line) assert(a.nvim_win_get_cursor(editor)[1] == line, "实时跳转行号错误：" .. line) end
  local function type_keys(keys, line, next_step)
    a.nvim_input(keys)
    after(function() at(line); next_step() end, 300)
  end
  open(editor, function(popup)
    type_keys("20", 20, function()
      type_keys("<BS>", 2, function()
        type_keys("<C-u>10", 10, function()
          -- 输入非法内容时恢复预览前视图，仍可继续修改。
          type_keys("<C-u>abc", 80, function()
            type_keys("<C-u>200", 200, function()
              a.nvim_input(vim.keycode("<Esc>"))
              after(function()
                assert(not a.nvim_win_is_valid(popup) and a.nvim_get_current_win() == editor)
                assert(a.nvim_get_current_buf() == buf and vim.bo[buf].modified)
                original_restored(editor, origin)
                assert(vim.fn.mode() == "n", "取消后未恢复普通模式：" .. vim.fn.mode())
                print("20 → 2 → 10 → 非法输入 → 200 → Esc 恢复光标滚动通过")
                vim.o.columns, vim.o.lines = 42, 20
                open(editor, function(second)
                  type_keys(":150", 150, function()
                    a.nvim_input(vim.keycode("<CR>"))
                    after(function()
                      assert(not a.nvim_win_is_valid(second) and a.nvim_get_current_win() == editor)
                      at(150)
                      open(editor, function(third)
                        type_keys("99999", 250, function()
                          a.nvim_input(vim.keycode("<CR>"))
                          after(function()
                            assert(not a.nvim_win_is_valid(third) and a.nvim_get_current_buf() == buf)
                            at(250)
                            print("窄屏居中、确认跳转、越界钳制与原生 Ctrl+P 保留通过")
                            vim.cmd("qa!")
                          end, 350)
                        end)
                      end)
                    end, 350)
                  end)
                end)
              end, 350)
            end)
          end)
        end)
      end)
    end)
  end)
end), 500)

vim.defer_fn(function() print("行号跳转测试超时"); vim.cmd("cquit 1") end, 25000)
