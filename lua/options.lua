require "nvchad.options"

-- These are only CMake defaults. Project presets and cache variables take precedence.
vim.env.CC = vim.env.CC or "C:/Program Files/LLVM/bin/clang.exe"
vim.env.CXX = vim.env.CXX or "C:/Program Files/LLVM/bin/clang++.exe"
vim.env.CMAKE_GENERATOR = vim.env.CMAKE_GENERATOR or "Ninja"
vim.env.LANG = vim.env.LANG or "en_US.UTF-8"
vim.env.LC_ALL = vim.env.LC_ALL or "en_US.UTF-8"

local o = vim.o
o.number = true
o.relativenumber = true
