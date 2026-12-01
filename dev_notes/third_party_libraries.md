# Third-Party Libraries

This document lists third-party libraries used by the active Tobasa CMake
targets. See [BUILD.md](../BUILD.md#dependency-setup) for build options and
provider selection.

Provider selection is implemented per dependency. A dependency can use:

- a CMake prebuilt-library option;
- VCPKG or CMake package discovery;
- a Tobasa source build or downloaded archive;
- a bundled header-only library;
- a system library or platform SDK.

The configuration summary printed after CMake configure shows the provider and
resolved state for each dependency.

## Bundled Libraries

| Library | Version in `CMakeLists.txt` | Use |
| --- | --- | --- |
| Asio | 1.38.2 | Standalone networking for HTTP and LIS. Bundled headers in `src/ext/asio`. |
| jwt-cpp | 0.7.1 | Web tokens. Bundled headers in `src/ext/jwt-cpp`. |
| nlohmann/json | 3.12.0 | JSON support. Bundled headers in `src/ext/nlohmann`. |
| utf8cpp | 4.0.8 | UTF-8 handling. Bundled headers in `src/ext/utf8cpp`. |
| fmt | 12.0.0 | Formatting fallback. Uses `src/ext/fmt` when `std::format` is unavailable and no package is selected. |
| spdlog | 1.17.0 | Logging. Uses `src/ext/spdlog` unless a discovered VCPKG or CMake package is available. |
| date/tz | 3.0.5 | Calendar and timezone fallback when the compiler standard library does not provide the required support. |

## Downloaded or Source-Built Libraries

| Library | Pinned source version | Provider behavior |
| --- | --- | --- |
| OpenSSL | 3.5.9 | Prepared with the Tobasa build script, downloaded and built, or selected with `TOBASA_USE_PREBUILT_OPENSSL`. Package discovery and VCPKG try `find_package(OpenSSL)`. |
| zlib | 1.3.2 | Prebuilt, discovered with CMake or VCPKG, or downloaded and built. Source builds use static zlib. |
| MiniZip | 1.3.1 | Prebuilt or package-discovered; normally uses zlib's MiniZip source. |
| Official SQLite3 | 3.54.1 | Prebuilt, discovered with CMake or VCPKG, or downloaded and built. |
| SQLite3 Multiple Ciphers | 2.7.1 | Selected with `TOBASA_USE_SQLITE3_MC=ON`, with prebuilt or package/source fallback. |
| PostgreSQL/libpq | 17.11 | Prepared or prebuilt with `TOBASA_SQL_USE_PREBUILT_LIBPQ`, discovered with CMake or VCPKG, or downloaded and built. |
| MariaDB Connector/C | 3.4.11 | Prebuilt, discovered with CMake/VCPKG or pkg-config, or downloaded and built. |
| nghttp2 | 1.71.0 | Enabled by `TOBASA_HTTP_USE_HTTP2`; supports prebuilt libraries, VCPKG/pkg-config discovery, and source/build fallback. |
| Protocol Buffers | 21.12 | Used for protobuf-based tests. Supports discovered or prebuilt libraries. |
| GoogleTest | 1.14.0 | Downloaded when tests are enabled and no suitable package target already exists. Override with `TOBASA_GOOGLETEST_VERSION`. |

The source archives and download cache are in `_downloads`. Prepared OpenSSL
and libpq builds are written under `_deps_bin` unless CMake variables override
their install directories.

## System and Package Libraries

| Library | Provider behavior |
| --- | --- |
| ODBC | Windows uses the platform ODBC SDK. Linux uses `find_package(ODBC)` or builds unixODBC 2.3.14 from source. |
| ADO | Windows SQL driver that uses the Windows ADO/COM implementation. |
| SQLite | The SQL module forces SQLite support on, so `TOBASA_SQL_USE_SQLITE=OFF` does not disable it. |
| PostgreSQL | Controlled by `TOBASA_SQL_USE_PGSQL=ON`. |
| MariaDB/MySQL | Controlled by `TOBASA_SQL_USE_MYSQL=ON`. |
| Protocol Buffers | Controlled by test and chat-related build options. |

On Linux, `TOBASA_FIND_DEPS=ON` enables package discovery. Package discovery
uses `find_package()` or pkg-config as implemented for each dependency.
`TOBASA_FIND_DEPS` is rejected on Windows.

VCPKG is available only with MSVC. With
`TOBASA_BUILD_WITH_VCPKG=ON`, CMake sets the VCPKG toolchain and target triplet
before `project()`.

The dependency-specific prebuilt options are:

- `TOBASA_USE_PREBUILT_OPENSSL`
- `TOBASA_SQL_USE_PREBUILT_LIBPQ`
- `TOBASA_USE_PREBUILT_ZLIB`
- `TOBASA_USE_PREBUILT_MINIZIP`
- `TOBASA_USE_PREBUILT_SQLITE3`
- `TOBASA_USE_PREBUILT_PROTOBUF`
- `TOBASA_HTTP_USE_PREBUILT_NGHTTP2`
- `TOBASA_SQL_USE_PREBUILT_MARIADB`

Paths for these libraries are defined in `CMakeDefaults.txt`. Enabling a
prebuilt option is required; defining a path alone does not select the library.

## Installation

The `TobasaDependencies` CMake install component contains locally built or
prepared third-party libraries and headers. It is controlled by
`TOBASA_INSTALL_DEPENDENCIES=ON` and can be installed separately:

```bash
cmake --install build-sdk --config Release --component TobasaDependencies
```

The `TobasaSDK` component contains Tobasa libraries and CMake package files.
External packages obtained from VCPKG or system package discovery are not
bundled and must be installed separately.

## Source-Build Linkage by Mode

The CRT column applies to MSVC. Prebuilt libraries and package-manager targets
use the linkage selected by their provider.

| Tobasa mode | MSVC CRT | OpenSSL | libpq | SQLite3 MC | MariaDB Connector/C |
| --- | --- | --- | --- | --- | --- |
| Shared components (`TOBASA_BUILD_SHARED_LIB=ON`, monolithic `OFF`) | Dynamic | Shared | Shared | Shared | Shared (`libmariadb`) |
| Monolithic shared (`TOBASA_BUILD_SHARED_LIB=ON`, monolithic `ON`) | Dynamic | Static | Static | Static | Shared (`libmariadb`) |
| Static (`TOBASA_BUILD_SHARED_LIB=OFF`) | Static | Static | Static | Static | Static (`mariadbclient`) |

MariaDB uses the DLL when either shared Tobasa mode is enabled. SQLite3 MC is
built shared only for shared-component mode and static for monolithic or static
mode.
