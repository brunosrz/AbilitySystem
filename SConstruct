#!/usr/bin/env python
import os
import sys

from methods import print_error


libname = "ability_system"

# --- Godot-style Environment Setup ---
# Inherit system environment to find site-packages and other user-installed libs
localEnv = Environment(ENV=os.environ.copy(), tools=["default"])

# Avoid issues when building with different versions of python
import pickle

localEnv.SConsignFile(
    File("#.sconsign{0}.dblite".format(pickle.HIGHEST_PROTOCOL)).abspath
)

# Use MD5 decider for absolute reliability in incremental builds.
localEnv.Decider("MD5")

# Prepend PATH to ensure system compilers are found consistently
localEnv.PrependENVPath("PATH", os.getenv("PATH"))

# Auto-detect CPU cores for parallel build if -j is not specified
if localEnv.GetOption("num_jobs") <= 1:
    cpu_count = os.cpu_count()
    if cpu_count and cpu_count > 1:
        localEnv.SetOption("num_jobs", cpu_count - 1)
        print(f"Auto-detected {cpu_count} CPU cores. Using {cpu_count - 1} for build.")

# --- SCons Cache ---
scons_cache_path = os.environ.get("SCONS_CACHE")
if not scons_cache_path and os.path.exists(".scons_cache"):
    scons_cache_path = os.path.abspath(".scons_cache")

if scons_cache_path:
    CacheDir(scons_cache_path)
    localEnv.NoCache(localEnv.Value(os.environ.get("PATH")))
    print(f"Using SCons cache at: {scons_cache_path}")

# --- Compilation Database (for IDEs) ---
if "compiledb" in ARGUMENTS:
    localEnv.Tool("compilation_db")
    localEnv.Alias("compiledb", localEnv.CompilationDatabase())

customs = ["custom.py"]
customs = [os.path.abspath(path) for path in customs]

opts = Variables(customs, ARGUMENTS)
opts.Add("tests", "Tests to run (no, unit, bridge, yes)", "no")
opts.Update(localEnv)

Help(opts.GenerateHelpText(localEnv))

env = localEnv.Clone()

if not os.path.isfile("godot-cpp/SConstruct"):
    print("godot-cpp is missing. Run 'git submodule update --init --recursive'.")
    sys.exit(1)

if not os.path.isfile("src/limboai/SConstruct"):
    print("LimboAI is missing. Run 'git submodule update --init --recursive'.")
    sys.exit(1)

godot_extension_api_version = ""
with open("deps.env", "r", encoding="utf-8") as deps_file:
    for line in deps_file:
        if line.startswith("GODOT_GDEXTENSION_API_VERSION="):
            godot_extension_api_version = line.split("=", 1)[1].strip()
            break
if not godot_extension_api_version:
    print_error("GODOT_GDEXTENSION_API_VERSION is missing from deps.env.")
    Exit(1)

# --- godot-cpp Build (Isolated from AS defines) ---
gcpp_env = env.Clone()
env = SConscript(
    "godot-cpp/SConstruct",
    {
        "env": gcpp_env,
        "customs": customs,
        "api_version": godot_extension_api_version,
    },
)
env.AppendUnique(CPPPATH=["godot-cpp/gen/include"])

# Now add AS-specific defines to the returned environment
if env["platform"] in ["macos", "ios"]:
    # The project root contains a plain-text `version` file. Keep it out of
    # angle-bracket header lookup so libc++ can include its standard <version>.
    env.Append(CPPFLAGS=["-iquote", "."])
    env.Append(CPPPATH=["src"])
else:
    env.Append(CPPPATH=[".", "src"])
env.Append(CPPDEFINES=["ABILITY_SYSTEM_GDEXTENSION"])

# --- Object Directory and Define Selection ---
tests_arg = ARGUMENTS.get("tests", env.get("tests", "no"))
bin_prefix = "bin"

if tests_arg != "no":
    bin_prefix = f"bin/test-{tests_arg}"
    env.Append(CPPDEFINES=["AS_TESTS_ENABLED"])
    if tests_arg == "unit":
        env.Append(CPPDEFINES=["AS_UNIT_TESTS_ENABLED"])
    elif tests_arg == "bridge":
        env.Append(CPPDEFINES=["AS_BRIDGE_TESTS_ENABLED"])
    elif tests_arg == "yes":
        env.Append(CPPDEFINES=["AS_UNIT_TESTS_ENABLED", "AS_BRIDGE_TESTS_ENABLED"])

# Configure object folder mapping (VariantDir)
env.VariantDir(f"src/{bin_prefix}", "src", duplicate=0)

# Collect all source files using the specific bin prefix
sources = []
sources += Glob(f"src/{bin_prefix}/*.cpp")
sources += Glob(f"src/{bin_prefix}/core/*.cpp")
sources += Glob(f"src/{bin_prefix}/resources/*.cpp")
sources += Glob(f"src/{bin_prefix}/scene/*.cpp")
sources += Glob(f"src/{bin_prefix}/editor/*.cpp")
sources += Glob(f"src/{bin_prefix}/compat/*.cpp")
sources += Glob(f"src/{bin_prefix}/bridge/*.cpp")

if tests_arg != "no":
    sources += Glob(f"src/{bin_prefix}/tests/*.cpp")

# --- LimboAI Integration ---
if os.path.isfile("src/limboai/SConstruct"):
    # Integrated sources into AS binary using the dynamic bin prefix
    env.VariantDir(f"src/{bin_prefix}/limboai", "src/limboai", duplicate=0)
    limbo_sources = Glob(f"src/{bin_prefix}/limboai/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/blackboard/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/blackboard/bb_param/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/bt/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/bt/tasks/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/bt/tasks/blackboard/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/bt/tasks/composites/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/bt/tasks/decorators/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/bt/tasks/misc/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/bt/tasks/scene/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/bt/tasks/utility/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/compat/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/hsm/*.cpp")
    if env["target"] != "template_release":
        limbo_sources += Glob(f"src/{bin_prefix}/limboai/editor/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/editor/debugger/*.cpp")
    limbo_sources += Glob(f"src/{bin_prefix}/limboai/util/*.cpp")

    sources += limbo_sources
    env.Append(CPPPATH=["src/limboai"])
    env.Append(CPPDEFINES=["LIMBOAI_GDEXTENSION"])
    env.Append(CPPDEFINES=[("limboai_init", "limboai_init_unused")])

    # Generate LimboAI version header
    sys.path.append("src/limboai")
    try:
        import limboai_version

        curr_dir = os.getcwd()
        os.chdir("src/limboai")
        try:
            limboai_version.generate_module_version_header()
        finally:
            os.chdir(curr_dir)
    except Exception as e:
        print(f"[SCONSTRUCT] Warning: Could not generate limboai_version.gen.h: {e}")


if env["target"] in ["editor"]:
    try:
        doc_data = env.GodotCPPDocData(
            f"src/{bin_prefix}/gen/doc_data.gen.cpp",
            source=Glob("src/doc_classes/*.xml"),
        )
        sources.append(doc_data)
    except AttributeError:
        pass

# Make extension compilation wait for generated godot-cpp headers during parallel builds.
objects = env.SharedObject(sources)
env.Depends(objects, "godot-cpp/gen/include/godot_cpp/classes/object.hpp")

# --- Target Definition ---
suffix = env["suffix"].replace(".dev", "").replace(".universal", "")
lib_filename = "{}{}{}{}".format(
    env.subst("$SHLIBPREFIX"), libname, suffix, env.subst("$SHLIBSUFFIX")
)

library = env.SharedLibrary(
    "addons/ability_system/{}/{}".format(bin_prefix, lib_filename),
    source=objects,
)

# --- Post-Build / Sync ---
post_build_script = os.path.join("utility", "post_build.py")
if os.path.exists(post_build_script):
    post_build_command = f'"{sys.executable}" "{post_build_script}" "$SOURCE"'
    post_build_action = env.Command("post_build_dummy", library, post_build_command)
    env.AlwaysBuild(post_build_action)
    env.Depends(post_build_action, library)
    Default(library, post_build_action)
else:
    Default(library)
