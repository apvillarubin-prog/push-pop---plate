#include "cooking_job.h"
#include "native_cleaning_tree.h"
#include "tray_trail.h"

#include <godot_cpp/godot.hpp>

using namespace godot;

extern "C" GDExtensionBool GDE_EXPORT kitchen_adt_init(
        GDExtensionInterfaceGetProcAddress get_proc_address,
        GDExtensionClassLibraryPtr library,
        GDExtensionInitialization *initialization) {
    GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
    init.register_initializer([](ModuleInitializationLevel level) {
        if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
            GDREGISTER_CLASS(KitchenQueue);
            GDREGISTER_CLASS(IngredientStack);
            GDREGISTER_CLASS(NativeCookingJob);
            GDREGISTER_CLASS(NativeCleaningTree);
            GDREGISTER_CLASS(NativeTrayTrail);
        }
    });
    init.register_terminator([](ModuleInitializationLevel) {});
    init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init.init();
}
