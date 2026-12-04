# Push, Pop & Plate

Open `project.godot` in the Windows x64 Godot 4.7.2 editor and press **F6** with `kitchen.tscn` open or **F5** to run the project. Use **WASD** to approach the counter. Drag a top ingredient onto another container to move it. Press **Esc** to return to the kitchen. Walking away and back opens the same puzzle state. **Reset** restores the starting layout.

## Build the Windows extension

For a fresh checkout, install Python and the Visual Studio **Desktop development with C++** workload with a Windows SDK. From PowerShell in the project root, run the following commands. The DLL is generated locally under `puzzle/bin`.

```powershell
python -m venv native/.venv
& .\native\.venv\Scripts\python.exe -m pip install scons==4.11.1
git clone --branch 4.5 https://github.com/godotengine/godot-cpp.git native/godot-cpp
git -C native/godot-cpp checkout 27d9dd23c83871e0619fca5dc2cddfbfd69e926a
& .\native\.venv\Scripts\scons.exe -C native platform=windows arch=x86_64 target=template_debug build_profile=build_profile.json -j 6
```

With MSYS2 UCRT64 GCC, put its `ucrt64\bin` directory on `PATH` and add `use_mingw=yes` to the SCons command. For a Windows release export, build again with `target=template_release`. See the [godot-cpp compatibility and build instructions](https://github.com/godotengine/godot-cpp).

## Run the tests

From an x64 Developer PowerShell for Visual Studio in the project root, compile and run the standalone C++ test.

```powershell
cl /nologo /std:c++17 /EHsc /W4 /I native/src /Fo:native/ /Fe:native/burger_puzzle_test.exe native/tests/burger_puzzle_test.cpp
& .\native\burger_puzzle_test.exe
```

After building the debug DLL, run the Godot smoke test. Point `$burgerGodot` at the console executable from your Godot download.

```powershell
$burgerGodot = "C:\path\to\Godot_v4.7.2-stable_win64_console.exe"
& $burgerGodot --headless --path . --editor --import
& $burgerGodot --headless --path . --script res://native/tests/kitchen_smoke.gd
```
