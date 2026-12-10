set_languages("c++17")
set_version("0.1.4")

-- MSVC has no gcov runtime, so only add the coverage mode where it can work.
if is_plat("windows") then
    add_rules("mode.debug", "mode.release")
else
    add_rules("mode.debug", "mode.release", "mode.coverage")
end

if is_plat("windows") then
    add_cxflags("/utf-8", "/W4", "/WX", "/wd4819")
else
    add_cxflags("-Wall", "-Wextra", "-Wpedantic", "-Werror")
    add_cxflags("-Wno-unused-command-line-argument", {force = true})
end

add_requires("doctest")
add_requires("nanobench")

-- ---------------------------------------------------------------------------
-- Options (mirror the CMake configuration)
-- ---------------------------------------------------------------------------
option("tests")
    set_default(true)
    set_showmenu(true)
    set_description("Build the doctest suite")

option("benchmarks")
    set_default(false)
    set_showmenu(true)
    set_description("Build the nanobench micro-benchmarks")

if is_mode("coverage") and is_plat("windows") then
    print("warning: coverage mode requires GCC/Clang (gcov); MSVC builds will not be instrumented")
end

-- ---------------------------------------------------------------------------
-- Library target
-- ---------------------------------------------------------------------------
target("fraction")
    set_kind("headeronly")
    add_headerfiles("include/(fraction/**.hpp)")
    add_includedirs("include", {public = true})
    add_rules("utils.install.cmake_importfiles")

-- ---------------------------------------------------------------------------
-- Tests
-- ---------------------------------------------------------------------------
if has_config("tests") then
    target("test_fraction")
        set_kind("binary")
        add_deps("fraction")
        add_files("tests/test_fraction.cpp")
        add_includedirs("include")
        add_packages("doctest")
        add_tests("default")
end

-- ---------------------------------------------------------------------------
-- Benchmarks
-- ---------------------------------------------------------------------------
if has_config("benchmarks") then
    target("benchmark_fraction")
        set_kind("binary")
        add_deps("fraction")
        add_files("tests/benchmark_fraction.cpp")
        add_includedirs("include")
        add_packages("nanobench")
end

-- ---------------------------------------------------------------------------
-- clang-tidy task
-- ---------------------------------------------------------------------------

task("clang-tidy")
    set_category("format")
    set_menu {
        usage = "xmake clang-tidy [options]",
        description = "Run clang-tidy static analysis",
    }
    on_run(function()
        local ea = {"--extra-arg=-std=c++17", "--extra-arg=-Iinclude"}
        local args = {"clang-tidy", "--quiet"}
        for _, a in ipairs(ea) do
            table.insert(args, a)
        end
        table.insert(args, "include/fraction/fraction.hpp")
        if not os.exec(table.concat(args, " ")) then
            os.exit(1)
        end
    end)

-- ---------------------------------------------------------------------------
-- Doxygen task
-- ---------------------------------------------------------------------------

task("doxygen")
    set_category("doc")
    set_menu {
        usage = "xmake doxygen",
        description = "Generate Doxygen HTML documentation",
    }
    on_run(function()
        os.mkdir("docs/doxygen")
        local ok, err = os.iorun("doxygen Doxyfile")
        if ok then
            print("Doxygen documentation generated in docs/doxygen/")
        else
            print("Error: doxygen not found or failed. Install with: pip install doxygen")
            os.exit(1)
        end
    end)
task("fix-format")
    set_category("format")
    set_menu {
        usage = "xmake fix-format",
        description = "Apply formatting fixes in-place",
    }
    on_run(function()
        local sources = {
            "include/fraction/fraction.hpp",
            "tests/test_fraction.cpp",
            "tests/benchmark_fraction.cpp",
            "xmake.lua",
        }
        for _, src in ipairs(sources) do
            if os.isfile(src) then
                if src:match("%.hpp$") or src:match("%.cpp$") then
                    os.exec("clang-format -i -style=file " .. src)
                    print("  fixed: " .. src)
                elseif src:match("%.cmake$") or src == "CMakeLists.txt" then
                    os.exec("cmake-format -i " .. src)
                    print("  fixed: " .. src)
                end
            end
        end
    end)
