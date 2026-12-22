DEPS_DIR = .deps
MINI_NVIM = $(DEPS_DIR)/mini.nvim

.PHONY: test test-file deps format

deps: $(MINI_NVIM)

$(MINI_NVIM):
	@mkdir -p $(DEPS_DIR)
	git clone --depth 1 https://github.com/nvim-mini/mini.nvim $(MINI_NVIM)

test: $(MINI_NVIM)
	nvim --headless -u tests/minimal_init.lua -l tests/run.lua

test-file: $(MINI_NVIM)
	nvim --headless -u tests/minimal_init.lua -l tests/run.lua $(FILE)

format:
	stylua lua plugin tests
