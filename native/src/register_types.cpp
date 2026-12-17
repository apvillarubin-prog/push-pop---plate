#include "chef_skins.h"
#include "cooking_job.h"
#include "customer_route.h"
#include "draw_pile.h"
#include "guest_registry.h"
#include "native_cleaning_tree.h"
#include "plate_tray.h"
#include "tray_trail.h"

#include <godot_cpp/godot.hpp>

using namespace godot;

extern "C" GDExtensionBool GDE_EXPORT kitchen_adt_init(
        GDExtensionInterfaceGetProcAddress get_proc_address,
        GDExtensionClassLibraryPtr library,
        GDExtensionInitialization *initialization) {
    GDExtensionBinding::InitObject init_object(get_proc_address, library, initialization);
    init_object.register_initializer([](ModuleInitializationLevel initialization_level) {
        if (initialization_level == MODULE_INITIALIZATION_LEVEL_SCENE) {
            GDREGISTER_CLASS(NativeChefSkins);
            GDREGISTER_CLASS(KitchenQueue);
            GDREGISTER_CLASS(IngredientStack);
            GDREGISTER_CLASS(NativeCookingJob);
            GDREGISTER_CLASS(NativeCleaningTree);
            GDREGISTER_CLASS(NativeTrayTrail);
            GDREGISTER_CLASS(NativeCustomerRoute);
            GDREGISTER_CLASS(NativeDrawPile);
            GDREGISTER_CLASS(NativeGuestRegistry);
            GDREGISTER_CLASS(NativePlateTray);
        }
    });
    init_object.register_terminator([](ModuleInitializationLevel) {});
    init_object.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init_object.init();
}
