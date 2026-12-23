# The commit boring-sys 5.4.0 bundles: boring-sys checks the headers and symbols it generates bindings for against it.
vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO google/boringssl
    REF d3bf4795ad5b79d646cddf2fec687da5b9b502db
    SHA512 a6813ad0e88201d48090073042511f7962c4550b3ce70aa12e2f5e83f204b5cf89be2c494c69bbb3b53de2dc2148f2362e17b2e6cbc804894dbf63ab7fcd384a
    PATCHES
        # boring-sys's own patch (boring-sys/patches/boring-pq.patch), which every boring-sys build applies.
        0001-boring-pq.patch
        # SSL_set_ws_super_padding: the padding extension of Windscribe's OpenSSL patch.
        0002-ws-super-padding.patch
)

set(OPTIONS "")
if(VCPKG_TARGET_IS_WINDOWS AND VCPKG_TARGET_ARCHITECTURE MATCHES "^(x86|x64)$")
    vcpkg_find_acquire_program(NASM)
    list(APPEND OPTIONS "-DCMAKE_ASM_NASM_COMPILER=${NASM}")
elseif(VCPKG_TARGET_IS_WINDOWS)
    # BoringSSL's Arm assembly for Windows is in .S files, which MSVC does not assemble: Clang assembles them, and MSVC
    # compiles the C and C++ as on the other Windows targets. Without the assembly BoringSSL does not detect the
    # processor's AES instructions and prefers ChaCha20, which sets our TLS handshake apart from Chrome's.
    find_program(CLANG NAMES clang PATHS "$ENV{ProgramFiles}/LLVM/bin" NO_CACHE)
    if(NOT CLANG)
        message(FATAL_ERROR "BoringSSL's Arm assembly for Windows needs Clang: winget install LLVM.LLVM")
    endif()
    list(APPEND OPTIONS
        "-DCMAKE_ASM_COMPILER=${CLANG}"
        "-DCMAKE_ASM_COMPILER_TARGET=aarch64-pc-windows-msvc"
    )
elseif(VCPKG_TARGET_IS_IOS)
    # CMake makes every program an app bundle on iOS and tvOS, and BoringSSL's install rule for bssl has no bundle destination.
    list(APPEND OPTIONS -DCMAKE_MACOSX_BUNDLE=OFF)
endif()

# BoringSSL builds with -Werror, which turns a newer compiler's or SDK's notices into errors (Xcode 27's libc++ on
# iOS 13); its warnings are not ours to fix.
if(NOT VCPKG_TARGET_IS_WINDOWS)
    string(APPEND VCPKG_C_FLAGS " -w")
    string(APPEND VCPKG_CXX_FLAGS " -w")
endif()

# Rust links these into shared libraries too (the mobile FFI library), which needs position-independent code.
vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${OPTIONS}
        -DBUILD_TESTING=OFF
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON
)
# Only the two libraries boring-sys links; the install target would also build the bssl tool.
vcpkg_cmake_build(TARGET ssl)
vcpkg_cmake_build(TARGET crypto)

# boring-sys's BORING_BSSL_PATH layout: lib/ with the libraries, include/openssl/ with the patched headers.
foreach(BUILD_TYPE IN ITEMS rel dbg)
    set(BUILD_DIR "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-${BUILD_TYPE}")
    if(NOT EXISTS "${BUILD_DIR}")
        continue()
    endif()
    set(LIB_DIR "${CURRENT_PACKAGES_DIR}/lib")
    if(BUILD_TYPE STREQUAL "dbg")
        set(LIB_DIR "${CURRENT_PACKAGES_DIR}/debug/lib")
    endif()
    file(GLOB LIBRARIES "${BUILD_DIR}/libcrypto.a" "${BUILD_DIR}/libssl.a" "${BUILD_DIR}/crypto.lib" "${BUILD_DIR}/ssl.lib")
    list(LENGTH LIBRARIES LIBRARY_COUNT)
    if(NOT LIBRARY_COUNT EQUAL 2)
        message(FATAL_ERROR "Expected libcrypto and libssl in ${BUILD_DIR}, found: ${LIBRARIES}")
    endif()
    foreach(LIBRARY IN LISTS LIBRARIES)
        get_filename_component(NAME "${LIBRARY}" NAME)
        # With Clang as its assembler CMake names a static library as GNU tools do, libcrypto.a; it is still lib.exe's
        # archive, and the MSVC linker boring-sys gives it to looks for crypto.lib.
        if(VCPKG_TARGET_IS_WINDOWS)
            string(REGEX REPLACE "^lib(.*)\\.a$" "\\1.lib" NAME "${NAME}")
        endif()
        file(INSTALL "${LIBRARY}" DESTINATION "${LIB_DIR}" RENAME "${NAME}")
    endforeach()
endforeach()
file(INSTALL "${SOURCE_PATH}/include/openssl" DESTINATION "${CURRENT_PACKAGES_DIR}/include")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
