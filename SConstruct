env = SConscript(".tools/godot-cpp/SConstruct")
lib = env.SharedLibrary("bin/liblife" + env["SHLIBSUFFIX"], source=Glob("native/*.cpp"))
Default(lib)
