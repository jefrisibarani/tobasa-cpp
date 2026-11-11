# Shared Monolithic Build

This mode combines enabled Tobasa modules into one shared library,
`tobasa_monolithic`, instead of building a separate shared library for each
module.

Enable it when configuring the project:

```text
-DTOBASA_BUILD_SHARED_LIB=ON
-DTOBASA_BUILD_MONOLITHIC_SHARED_LIB=ON
```

`TOBASA_BUILD_MONOLITHIC_SHARED_LIB` defaults to `OFF` and requires
`TOBASA_BUILD_SHARED_LIB=ON`. With the monolithic option off, shared modules
are built separately. Turning shared builds off disables the monolithic option.

## Linking

The usual component targets remain available as interface targets linked to
`tobasa_monolithic`. Applications can keep their existing link declarations:

```cmake
target_link_libraries(webservice PRIVATE tobasa tobasasql tobasahttp tobasaweb)
```

The `tobasa::monolithic` alias is also available for directly linking the
shared library. The monolithic DLL contains the module code; it does not load
separate component DLLs.

## Runtime DLLs on Windows

For Windows shared builds, `tobasa_stage_shared_runtime` copies
`tobasa_monolithic` beside the application and stages its resolved non-system
DLL dependencies. Unresolved or conflicting dependencies produce warnings.
When monolithic mode is off, the helper stages the component DLLs instead.
Runtime staging is disabled for static builds and non-Windows platforms.

## Build

With a build tree configured for monolithic mode, build the library and app:

```powershell
cmake --build build --target tobasa_monolithic webservice
```
