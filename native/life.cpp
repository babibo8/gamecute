#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <array>
#include <cmath>

using namespace godot;

// Time units are simulated hours. x = satiety, y = energy, z = joy.
class SpiritLife : public RefCounted {
    GDCLASS(SpiritLife, RefCounted)
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("advance", "needs", "hours", "action"), &SpiritLife::advance);
        ClassDB::bind_method(D_METHOD("choose", "needs", "hour", "last", "personality"), &SpiritLife::choose);
    }
public:
    Vector3 advance(Vector3 needs, double hours, int action) const {
        const Vector3 rate(action == 1 ? 72 : -5, action == 2 ? 36 : -4,
                          action >= 3 ? 11 : -3);
        return (needs + rate * hours).clamp(Vector3(), Vector3(100,100,100));
    }

    int choose(Vector3 needs, double hour, int last, int personality) const {
        const bool night = hour >= 22 || hour < 6;
        // Hunger can override the sleep rhythm. Different residents have a
        // favourite pastime and a different phase to their daily routines.
        std::array<double, 6> score = {
            0., (76-needs.x)*1.3, (night ? 110 : 62)-needs.y,
            18 + (80-needs.z)*.35, 22., 20.
        };
        for (int i = 3; i <= 5; ++i)
            score[i] += (i == 3+personality%3 ? 5 : 0)
                      + 9*std::cos(hour*1.8 + i*2.1 + personality);
        if (last >= 3 && last <= 5) score[last] -= 32;
        if (last == 2 && night && needs.y < 96) score[2] += 30;
        return int(std::max_element(score.begin()+1, score.end())-score.begin());
    }
};

static void init_life(ModuleInitializationLevel level) {
    if (level == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(SpiritLife);
}
static void end_life(ModuleInitializationLevel) {}
extern "C" GDExtensionBool GDE_EXPORT life_init(GDExtensionInterfaceGetProcAddress proc,
    GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
    GDExtensionBinding::InitObject obj(proc, lib, init);
    obj.register_initializer(init_life);
    obj.register_terminator(end_life);
    obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return obj.init();
}
