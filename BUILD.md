# Building Tobasa C++ Framework

Tobasa uses CMake. Configure the build from the repository root, then build the generated tree. The project requires C++17; CMake enables C++20 where the compiler and standard library support the required features.

## Prerequisites

- CMake 3.24 or newer.
- A C++17-capable compiler. The repository has Windows/MSVC and Linux/GCC build paths.

### Tested Environments

| Environment | Compiler | CMake | Windows SDK |
| --- | --- | --- | --- |
| Ubuntu Server 20.04.5 | GCC 9.4.0 | 3.25.2 | N/A |
| Ubuntu Server 26.04.1 | GCC 15.2.0 | 4.2.3 | N/A |
| Windows 10 (10.0.19045) | Visual Studio 2022 (v14.34), MSVC 19.34.31937.0 | 4.5.1 | 10.0.22000.0 |
| Windows 11 (10.0.22000) | Visual Studio 2017 (v14.16), MSVC 14.16.27023 | 4.5.1 | 10.0.19041.0 |

## Dependency Setup

CMake selects third-party libraries independently for each dependency. The
available providers are:

| Provider | Option | Platforms |
| --- | --- | --- |
| Source/bundled dependency | Default | Windows and Linux |
| Prebuilt library | Dependency-specific `TOBASA_*PREBUILT*` option | As implemented for that dependency |
| VCPKG | `TOBASA_BUILD_WITH_VCPKG=ON` | MSVC on Windows only |
| CMake package discovery | `TOBASA_FIND_DEPS=ON` | Linux; rejected on Windows |

By default, CMake downloads and builds dependencies that are not supplied by a
package or prebuilt library. Some source builds require additional host tools:

- `patch` is required for CMake configure on Windows and Linux.
- OpenSSL source builds require Perl. Windows builds also require NASM and
  `nmake`.
- libpq source builds require Python, Meson, Ninja, Flex, and Bison.

On Windows, `CMakeDefaults.txt` can set the executable paths. If they are
left unset, CMake searches `PATH`.


The dependency inventory and source
selection rules are in
[Third-Party Libraries](dev_notes/third_party_libraries.md).

### Windows

VCPKG is supported only with MSVC. Enable it with
`-DTOBASA_BUILD_WITH_VCPKG=ON`. Configure the VCPKG toolchain and triplet in
`CMakeDefaults.txt` to match the local VCPKG installation and Visual Studio
version.

Prebuilt-library options default to `OFF`. Setting a path in
`CMakeDefaults.txt` alone does not enable a library. Enable the dependency's
option explicitly, and match the architecture, toolset, and runtime linkage.

### Linux

Use `-DTOBASA_FIND_DEPS=ON` to enable CMake package discovery. Keep
`TOBASA_BUILD_WITH_VCPKG=OFF`; VCPKG is rejected outside MSVC. Dependencies
that do not support package discovery use the Tobasa source/bundled path.


## Configure and Build

### Windows with Visual Studio 2017

```powershell
cmake -S . -B build -G "Visual Studio 15 2017" -A x64
cmake --build build --config Debug
cmake --build build --config Release
```

### Linux with GCC

```bash
cmake -S . -B build -G "Unix Makefiles" -DCMAKE_BUILD_TYPE=Release
cmake --build build
```

## Main Build Options

Options and defaults are defined in the top-level `CMakeLists.txt`. Pass overrides to `cmake -S . -B build`.

| Option | Default | Effect |
| --- | --- | --- |
| `TOBASA_BUILD_SHARED_LIB` | `ON` | Build Tobasa modules as shared libraries and use the dynamic MSVC runtime. `OFF` builds static libraries and uses the static MSVC runtime. |
| `TOBASA_BUILD_MONOLITHIC_SHARED_LIB` | `OFF` | Combine Tobasa modules into one shared library. Requires `TOBASA_BUILD_SHARED_LIB=ON`; CMake forces this option off when shared builds are disabled. |
| `TOBASA_BUILD_WITH_VCPKG` | `OFF` | Use VCPKG. Supported only with MSVC; keep `OFF` on Linux. |
| `TOBASA_FIND_DEPS` | `OFF` | Discover dependencies through the package mechanisms used by each module. |
| `TOBASA_BUILD_LIS_ENGINE` | `ON` | Include the LIS engine. |
| `TOBASA_BUILD_SAMPLES` | `ON` | Add the sample applications and plugins to the build. |
| `TOBASA_BUILD_TESTS` | `ON` | Build test modules. GoogleTest is fetched during configuration. |
| `TOBASA_BUILD_TESTS_SQLDB_INTEGRATION` | `ON` | Include SQL database integration tests when tests and the relevant driver are enabled. |
| `TOBASA_BUILD_TESTS_WSCHAT_USE_PROBUF` | `ON` | Include protobuf-based websocket tests; this option is disabled when tests are disabled. |
| `TOBASA_HTTP_USE_HTTP2` | `ON` | Enable HTTP/2 support; nghttp2 is required. |
| `TOBASA_BUILD_IN_MEMORY_RESOURCES` | `ON` | Compile selected application resources into the executable. |
| `TOBASA_BUILD_IN_MEMORY_TZDB` | `ON` | Use the bundled timezone library and, when enabled, compile timezone data into the build. With this `OFF`, package lookup can use the `date` package when `TOBASA_FIND_DEPS` or VCPKG is enabled. |
| `TOBASA_USE_SQLITE3_MC` | `OFF` | Use SQLite3 Multiple Ciphers instead of official SQLite3. |
| `TOBASA_CREATE_PACKAGE_OUTPUT_DIR` | `OFF` | Create runtime package directories for targets that enable this behavior. |
| `TOBASA_INSTALL_RUNTIME_DEPENDENCIES` | `ON` | Copy runtime dependencies for Windows shared-library builds during installation. |
| `TOBASA_INSTALL_DEPENDENCIES` | `ON` | Install dependency libraries and headers built from source or prepared by Tobasa. |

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


## Install the SDK and dependencies

The `TobasaSDK` install component contains Tobasa libraries, public headers,
generated configuration headers, and CMake package files. Build the libraries
before installing:

```bash
cmake -S . -B build-sdk -DCMAKE_INSTALL_PREFIX=<install-prefix>
cmake --build build-sdk --config Release --parallel
cmake --install build-sdk --config Release --component TobasaSDK
cmake --install build-sdk --config Release --component TobasaDependencies
```

The `TobasaSDK` and `TobasaDependencies` components can be installed separately.
`TobasaDependencies` installs third-party libraries that Tobasa built or
prepared locally. External dependencies from VCPKG or package discovery must
still be installed and made discoverable separately.

```cmake
find_package(Tobasa CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE Tobasa::tobasaweb)
```

Set `Tobasa_DIR` to the installed `lib/cmake/Tobasa` directory, or add the
install prefix to `CMAKE_PREFIX_PATH`, when it is not in CMake's default
search paths.