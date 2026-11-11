# Third-Party Libraries

This inventory covers third-party libraries referenced by the active CMake
targets. Provider selection is per library: prebuilt options, VCPKG,
`TOBASA_FIND_DEPS`, and source builds are not available in the same way for
every dependency. See [BUILD.md](../BUILD.md#dependency-setup) for the general
selection order.

## Bundled and Fetched Sources

| Library | Use and source selection |
| --- | --- |
| Asio | Networking in HTTP and LIS. Bundled headers in `src/ext/asio`. |
| date/tz | Calendar and time zones when the standard library lacks support. Uses `src/ext/date`, unless package discovery is selected with in-memory timezone data disabled. |
| fmt | Formatting when `std::format` is unavailable. Uses `src/ext/fmt`, or `find_package(fmt CONFIG)` with VCPKG/`TOBASA_FIND_DEPS`. |
| GoogleTest | Tests. FetchContent downloads `v1.14.0` when tests are enabled and `GTest::gtest_main` is not already available. Override with `TOBASA_GOOGLETEST_VERSION`. |
| jwt-cpp | Web token support. Bundled headers in `src/ext/jwt-cpp`. |
| MariaDB Connector/C | MySQL/MariaDB SQL driver. Uses `src/ext/mariadb-connector-c` or fetches `v3.4.11`; package and prebuilt options are also available. |
| Minizip | ZIP support from zlib's `contrib/minizip`; enabled when Tobasa builds zlib from source. |
| nghttp2 | HTTP/2, enabled by default. Uses `src/ext/nghttp2` or fetches `v1.71.0`; can also use VCPKG, pkg-config, or a prebuilt library. |
| nlohmann/json | JSON support in core and web. Bundled headers in `src/ext/nlohmann`. |
| OpenSSL | TLS for HTTP and source-built SQL dependencies. Defaults to fetching and building `3.5.9`; prebuilt and package-discovery options are available. |
| PostgreSQL/libpq | PostgreSQL SQL driver. Uses `src/ext/postgresql` if available; otherwise downloads `REL_17_11` for its source build. Prebuilt and package-discovery options are also available. |
| spdlog | Logging in Tobasa Web. Uses bundled headers in `src/ext/spdlog`, or `find_package(spdlog)` with VCPKG/`TOBASA_FIND_DEPS`. |
| SQLite3 MC | SQLite SQL driver. Uses `src/ext/sqlite3mc` or fetches `v2.6.1`; prebuilt and package-discovery options are also available. CMake currently forces `TOBASA_SQL_USE_SQLITE=ON`. |
| utf8cpp | UTF-8 handling in core. Bundled headers in `src/ext/utf8cpp`. |
| zlib | Compression in HTTP and MariaDB Connector/C. Uses `src/ext/zlib` or fetches `v1.3.2`; prebuilt and package-discovery options are also available. Source builds use static zlib. |

The source directories are conditional inputs, not a promise that every build
compiles every library. For example, `fmt` and `date/tz` are unnecessary when
the corresponding standard-library feature is available. The libpng helpers
and image paths in `CMakeDefaults.txt` are not used by the active target graph.

## System and Package Dependencies

| Dependency | Use and provider |
| --- | --- |
| ADO | Windows SQL driver; uses Windows ADO/COM facilities. |
| ODBC | SQL driver; uses `find_package(ODBC REQUIRED)` when enabled. |
| Protocol Buffers | Websocket tests or chat module. Uses `find_package(Protobuf)` with VCPKG/`TOBASA_FIND_DEPS`; otherwise uses the configured `TOBASA_PROTOBUF_DIR`. |
| OpenSSL, PostgreSQL, zlib, SQLite3 MC, MariaDB Connector/C, nghttp2 | These can use packages or prebuilt libraries according to their respective options and platform. MariaDB and nghttp2 use pkg-config with `TOBASA_FIND_DEPS=ON` outside VCPKG. |

## Source-Build Linkage by Mode

This table describes the linkage requested for source-built dependencies. The
CRT column applies to MSVC; prebuilt libraries and package-manager targets may
use the linkage selected by their provider.

| Tobasa mode | MSVC CRT | OpenSSL | libpq | SQLite3 MC | MariaDB Connector/C |
| --- | --- | --- | --- | --- | --- |
| Shared components (`TOBASA_BUILD_SHARED_LIB=ON`, monolithic `OFF`) | Dynamic | Shared | Shared | Shared | Shared (`libmariadb`) |
| Monolithic shared (`TOBASA_BUILD_SHARED_LIB=ON`, monolithic `ON`) | Dynamic | Shared | Shared | Static (`sqlite3mc_static`) | Shared (`libmariadb`) |
| Static (`TOBASA_BUILD_SHARED_LIB=OFF`) | Static | Static | Static | Static (`sqlite3mc_static`) | Static (`mariadbclient`) |

OpenSSL and libpq follow `TOBASA_BUILD_SHARED_LIB`. MariaDB selects its DLL
for either shared mode. SQLite3 MC is an exception: CMake builds it shared only
for shared-component mode and static for monolithic or static mode. When
OpenSSL is source-built, `mariadb_obj` depends on the OpenSSL build target so
the headers are ready before MariaDB's C sources compile.

Database integration tests may require running database services and local
test configuration.
