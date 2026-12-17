env = Environment(tools=["default"], PLATFORM="")
if ARGUMENTS.get("platform") == "windows" and ARGUMENTS.get("use_llvm") == "yes":
    # godot-cpp 4.5 uses realloc/free without including stdlib on LLVM-MinGW.
    env.Append(CXXFLAGS=["-include", "stdlib.h"])
env = SConscript(".tools/godot-cpp/SConstruct", exports="env")
lib = env.SharedLibrary("bin/liblife" + env["SHLIBSUFFIX"], source=Glob("native/*.cpp"))
Default(lib)
