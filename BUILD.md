# Building Tobasa C++ Framework

Tobasa uses CMake. Configure the build from the repository root, then build the generated tree. The project requires C++17; CMake enables C++20 where the compiler and standard library support the required features.

## Prerequisites

- CMake 3.24 or newer.
- A C++17-capable compiler. The repository has Windows/MSVC and Linux/GCC build paths.

### Tested Environments

| Environment | Compiler | CMake | Windows SDK |
| --- | --- | --- | --- |
| Ubuntu Server 20.04.5 | GCC 9.4.0 | 3.25.2 | N/A |
| Windows 10 (10.0.19045) | Visual Studio 2022 (v14.34), MSVC 19.34.31937.0 | 3.22.2 | 10.0.22000.0 |
| Windows 11 (10.0.22000) | Visual Studio 2017 (v14.16), MSVC 14.16.27023 | 3.22.2 | 10.0.19041.0 |

## Dependency Setup

Each dependency selects its provider independently: an enabled library-specific
prebuilt option takes precedence, followed by VCPKG, package discovery when
`TOBASA_FIND_DEPS=ON`, then bundled source or a CMake download. Package
discovery uses the method required by each library, such as `find_package()`
or pkg-config. Exceptions: GNU builds discover PostgreSQL even when
`TOBASA_FIND_DEPS=OFF`, and enabled ODBC always uses `find_package(ODBC)`.

### Windows

VCPKG is MSVC-only. To enable it, configure `VCPKG_TOOLCHAIN_FILE_DEF`,
`VCPKG_OVERLAY_PORTS_DEF`, and
`VCPKG_TARGET_TRIPLET_DEF` in `CMakeDefaults.txt` for the local VCPKG
installation and selected Visual Studio version. The checked-in defaults
point to `d:/vcpkg` and generate a triplet such as
`x64-windows-static-vs2022` from the selected library mode and `MSVS_VER`.
In non-VCPKG builds, prebuilt-library options default to `OFF`; paths in
`CMakeDefaults.txt` alone do not enable them. Match the compiler, VCPKG triplet,
and prebuilt libraries by architecture, toolset, and runtime linkage.

### Linux

VCPKG is unsupported. With `TOBASA_FIND_DEPS=ON`, install the development
packages required by enabled features; MariaDB Connector/C and nghttp2 use
pkg-config. Otherwise, dependencies generally use bundled or fetched source.

## Configure and Build

### Windows with Visual Studio 2022

The following is a static, non-VCPKG configuration. The default for
`TOBASA_BUILD_SHARED_LIB` is `ON`, so pass `OFF` explicitly for a static build.

```powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64 `
   -DTOBASA_BUILD_SHARED_LIB=OFF `
   -DTOBASA_BUILD_MONOLITHIC_SHARED_LIB=OFF
cmake --build build --config Debug --parallel
cmake --build build --config Release --parallel
```

The checked-in `build_all.cmd` uses the Visual Studio 2017 generator, while
`CMakeDefaults.txt` defaults to VS 2022 dependency packages. If using that
helper, update its generator and the dependency version settings so they
match. The helper configures one `build` directory and builds both Debug and
Release.

### Linux with GCC

```bash
cmake -S . -B build -G "Unix Makefiles" \
   -DTOBASA_BUILD_WITH_VCPKG=OFF \
   -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
```

For a Debug build, configure a separate directory with `-DCMAKE_BUILD_TYPE=Debug`. The `build_all.sh` helper does this in `build_d` and `build_r`.


## Main Build Options

Options and defaults are defined in the top-level `CMakeLists.txt`. Pass overrides to `cmake -S . -B build`.

| Option | Default | Effect |
| --- | --- | --- |
| `TOBASA_BUILD_SHARED_LIB` | `ON` | Build Tobasa modules as shared libraries and use the dynamic MSVC runtime. `OFF` builds static libraries and uses the static MSVC runtime. |
| `TOBASA_BUILD_MONOLITHIC_SHARED_LIB` | `OFF` | Combine Tobasa modules into one shared library. Requires `TOBASA_BUILD_SHARED_LIB=ON`; CMake forces this option off when shared builds are disabled. |
| `TOBASA_BUILD_WITH_VCPKG` | `OFF` | Use VCPKG. Supported only with MSVC; keep `OFF` on Linux. |
| `TOBASA_FIND_DEPS` | `OFF` | Discover dependencies through the package mechanisms used by each module. |
| `TOBASA_USE_PREBUILT_OPENSSL` | `OFF` | Use the configured prebuilt OpenSSL installation instead of source-building it. |
| `TOBASA_BUILD_LIS_ENGINE` | `ON` | Include the LIS engine. |
| `TOBASA_BUILD_TESTS` | `ON` | Build test modules. GoogleTest is fetched during configuration. |
| `TOBASA_BUILD_TESTS_SQLDB_INTEGRATION` | `ON` | Include SQL database integration tests when tests and the relevant driver are enabled. |
| `TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF` | `ON` | Include protobuf-based websocket tests; this option is disabled when tests are disabled. |
| `TOBASA_HTTP_USE_HTTP2` | `ON` | Enable HTTP/2 support; nghttp2 is required. |
| `TOBASA_BUILD_IN_MEMORY_RESOURCES` | `ON` | Compile selected application resources into the executable. |
| `TOBASA_BUILD_IN_MEMORY_TZDB` | `ON` | Use the bundled timezone library and, when enabled, compile timezone data into the build. With this `OFF`, package lookup can use the `date` package when `TOBASA_FIND_DEPS` or VCPKG is enabled. |

The SQL driver options `TOBASA_SQL_USE_PGSQL`, `TOBASA_SQL_USE_ADODB`, `TOBASA_SQL_USE_ODBC`, `TOBASA_SQL_USE_SQLITE`, and `TOBASA_SQL_USE_MYSQL` default to `ON`. The current SQL CMake configuration forces SQLite support on, so `TOBASA_SQL_USE_SQLITE=OFF` does not disable it.

Examples:

```bash
# Static libraries, no tests, and no HTTP/2
cmake -S . -B build-static \
   -DTOBASA_BUILD_WITH_VCPKG=OFF \
   -DTOBASA_BUILD_SHARED_LIB=OFF \
   -DTOBASA_BUILD_TESTS=OFF \
   -DTOBASA_HTTP_USE_HTTP2=OFF

# One shared Tobasa library (CMake 3.24 or newer)
cmake -S . -B build-monolithic \
   -DTOBASA_BUILD_SHARED_LIB=ON \
   -DTOBASA_BUILD_MONOLITHIC_SHARED_LIB=ON
```

## Tests and Targets

Run registered tests after building:

```bash
ctest --test-dir build -C Debug --output-on-failure
```

Use `-C Release` for Release builds. SQL integration tests need configured
database services. Websocket tests use protobuf; set `TOBASA_PROTOBUF_DIR` when
package lookup is disabled. List available targets with
`cmake --build build --target help`.

## Outputs

The default package destination is `_output` and can be changed with `TOBASA_PACKAGE_OUTPUT_DIR`. Application and sample targets with packaging commands copy their runtime files into a per-target directory under `_output`, with `debug` or `release` configuration subdirectories. Test executables are placed under the build tree; exact targets and outputs depend on enabled options and the selected generator.

## Build Modes

- **Static components:** `TOBASA_BUILD_SHARED_LIB=OFF`.
- **Shared components:** default mode; each Tobasa module is a shared library.
- **Monolithic shared:** combines Tobasa module sources into
   `tobasa_monolithic`; requires `TOBASA_BUILD_SHARED_LIB=ON`.

These options control Tobasa targets. Dependency selection and linkage are
configured separately; see [Dependency Setup](#dependency-setup). On Windows,
the VCPKG triplet uses the mode prefix `static`, `tbs-shared`, or
`tbs-shared-monolithic`, followed by the Visual Studio version.


## Install the SDK

The `TobasaSDK` install component contains Tobasa libraries, public headers,
generated configuration headers, and CMake package files. Build the libraries
before installing:

```bash
cmake -S . -B build-sdk -DCMAKE_INSTALL_PREFIX=<install-prefix>
cmake --build build-sdk --config Release --parallel
cmake --install build-sdk --config Release --component TobasaSDK
```

The SDK does not bundle third-party dependencies. Install the dependencies
enabled in the Tobasa build separately and make them discoverable to CMake
(and pkg-config where used). 

```cmake
find_package(Tobasa CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE Tobasa::tobasaweb)
```

Set `Tobasa_DIR` to the installed `lib/cmake/Tobasa` directory, or add the
install prefix to `CMAKE_PREFIX_PATH`, when it is not in CMake's default
search paths.