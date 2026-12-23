set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

# Making a universal binary for Mac with lipo util
if(VCPKG_TARGET_IS_OSX)
   set(CTRLD_FILE_NAME_ARM64 "ctrld_${VERSION}_darwin_arm64")
   set(CTRLD_FILE_NAME_AMD64 "ctrld_${VERSION}_darwin_amd64")

   vcpkg_download_distfile(ARCHIVE_ARM64
      URLS "https://github.com/Control-D-Inc/ctrld/releases/download/v${VERSION}/${CTRLD_FILE_NAME_ARM64}.tar.gz"
      FILENAME "${CTRLD_FILE_NAME_ARM64}.tar.gz"
      SHA512 5641c67e2f249fe5db89d43bf3079e6cac7e9367bf35256855d162b1cea80fa9207dbd62c3ce104242150130394b1c112095e730a5a98019b11a3de959105b66
   )
   vcpkg_download_distfile(ARCHIVE_AMD64
      URLS "https://github.com/Control-D-Inc/ctrld/releases/download/v${VERSION}/${CTRLD_FILE_NAME_AMD64}.tar.gz"
      FILENAME "${CTRLD_FILE_NAME_AMD64}.tar.gz"
      SHA512 50c369210c239b7e8e0c02121cc8d0ada954fa4eeb8898075cd5e5a0e5d8852bfc31028af2cc12059437e9e60ca6c1d8540a247d0243188788be58d2e28a7874
   )

   vcpkg_extract_source_archive(SOURCE_PATH_ARM64
      ARCHIVE "${ARCHIVE_ARM64}"
   )
   vcpkg_extract_source_archive(SOURCE_PATH_AMD64
      ARCHIVE "${ARCHIVE_AMD64}"
   )

   vcpkg_execute_build_process(
      COMMAND "lipo" "${SOURCE_PATH_AMD64}/${CTRLD_FILE_NAME_AMD64}/ctrld" "${SOURCE_PATH_ARM64}/${CTRLD_FILE_NAME_ARM64}/ctrld" -create -output ctrld
      WORKING_DIRECTORY "${SOURCE_PATH_AMD64}"
      LOGNAME "ctrld_${TARGET_TRIPLET}.log"
   )
   vcpkg_copy_tools(TOOL_NAMES ctrld${EXECUTABLE_EXTENSION}
                    SEARCH_DIR ${SOURCE_PATH_AMD64}
                    AUTO_CLEAN)

else()
   if(VCPKG_TARGET_IS_WINDOWS)
      set(ARCHIVE_EXTENSION "zip")
      if(VCPKG_TARGET_ARCHITECTURE MATCHES "x64")
         set(CTRLD_FILE_NAME "ctrld_${VERSION}_windows_amd64")
         set(CTRLD_SHA512 d602dfea30a0443c94c8401cbc7b480fa90f9ca301a595f4d28bd1b449474e2e3acad7e85a859ef66fc2e9f4af81a0e249fc84058b7e91c027bee83bb7739624)
      elseif(VCPKG_TARGET_ARCHITECTURE MATCHES "arm64")
         set(CTRLD_FILE_NAME "ctrld_${VERSION}_windows_arm64")
         set(CTRLD_SHA512 b6be44fee8836f756c9f66ed2b53a169648fcbae137630f91137ab977105268fb167cea4bd27acc2503c9a4670bbbaa4a3a5f5021eb5fc54f77d999860b7aa7b)
      else()
         message(FATAL_ERROR "Unsupported Windows architecture.")
      endif()
   elseif(VCPKG_TARGET_IS_LINUX)
      set(ARCHIVE_EXTENSION "tar.gz")
      if(VCPKG_TARGET_ARCHITECTURE MATCHES "x64")
         set(CTRLD_FILE_NAME "ctrld_${VERSION}_linux_amd64")
         set(CTRLD_SHA512 135983e771f34f94459610795cadc53f8bfee8a09435c7e90180c1bc1f4b072e65dd3c774acbcc0c5492996a26cf45112eb8406bdaf79a305bfb197a49e8fed1)
      elseif(VCPKG_TARGET_ARCHITECTURE MATCHES "arm64")
         set(CTRLD_FILE_NAME "ctrld_${VERSION}_linux_arm64")
         set(CTRLD_SHA512 2c37d592b23b0991908757aa03e15007e34c5044d00310a7ba427aff0020ea02eb8b214094031667d2e854d5566a6e3b2f14dc3a7471456be9ddf0dee5907065)
      else()
         message(FATAL_ERROR "Unsupported Linux architecture.")
      endif()
   else()
      message(FATAL_ERROR "Unsupported platform.")
   endif()

   vcpkg_download_distfile(ARCHIVE
      URLS "https://github.com/Control-D-Inc/ctrld/releases/download/v${VERSION}/${CTRLD_FILE_NAME}.${ARCHIVE_EXTENSION}"
      FILENAME "${CTRLD_FILE_NAME}.${ARCHIVE_EXTENSION}"
      SHA512 "${CTRLD_SHA512}"
   )
   vcpkg_extract_source_archive(SOURCE_PATH
      ARCHIVE "${ARCHIVE}"
   )

   if(VCPKG_TARGET_IS_LINUX)
      # Control D compresses its Linux binary with UPX. Such a binary needs memory that is writable and executable at
      # once, so it crashes at startup in a systemd service with MemoryDenyWriteExecute=. UPX is downloaded because
      # the distributions' own can be too old to unpack it (Ubuntu 22.04's 3.96 is).
      set(UPX_VERSION 5.3.1)
      cmake_host_system_information(RESULT HOST_ARCHITECTURE QUERY OS_PLATFORM)
      if(HOST_ARCHITECTURE STREQUAL "x86_64")
         set(UPX_FILE_NAME "upx-${UPX_VERSION}-amd64_linux")
         set(UPX_SHA512 f4a576f57739f13f50093995397dac8003e76b75fc1cf0cb83949e4f1faeae75d905acfd0776fc0659ce03e8e277892a64e2bd1dfbe1e176153d293634010aa7)
      elseif(HOST_ARCHITECTURE STREQUAL "aarch64")
         set(UPX_FILE_NAME "upx-${UPX_VERSION}-arm64_linux")
         set(UPX_SHA512 b3b2fcbb6ef765ac8ffd428a084d945b4517db8059675973a505f92ddfc8cae60cc3a81d72934f7c81fe15c3c48139f272cf067b6f28f5ad6130602695e0188f)
      else()
         message(FATAL_ERROR "Unsupported build machine architecture: ${HOST_ARCHITECTURE}")
      endif()
      vcpkg_download_distfile(UPX_ARCHIVE
         URLS "https://github.com/upx/upx/releases/download/v${UPX_VERSION}/${UPX_FILE_NAME}.tar.xz"
         FILENAME "${UPX_FILE_NAME}.tar.xz"
         SHA512 "${UPX_SHA512}"
      )
      vcpkg_extract_source_archive(UPX_PATH
         ARCHIVE "${UPX_ARCHIVE}"
      )
      vcpkg_execute_build_process(
         COMMAND "${UPX_PATH}/upx" -d -q "${SOURCE_PATH}/${CTRLD_FILE_NAME}/ctrld"
         WORKING_DIRECTORY "${SOURCE_PATH}/${CTRLD_FILE_NAME}"
         LOGNAME "upx-${TARGET_TRIPLET}"
      )
   endif()

   vcpkg_copy_tools(TOOL_NAMES ctrld
                    SEARCH_DIR ${SOURCE_PATH}/${CTRLD_FILE_NAME}
                    AUTO_CLEAN)
endif()


vcpkg_download_distfile(LICENSE_PATH
    URLS "https://raw.githubusercontent.com/Control-D-Inc/ctrld/v${VERSION}/LICENSE"
    FILENAME "ctrld_${VERSION}_LICENSE"
    SHA512 0eac5f6137ecc52afb58bc23b7fb129e54f04f2620566dd6703cbf060528eb5a8a0159c3fd99106aa04c41a122ec27e530e5cc2ed2db1db503c85233ac37cd8e
)

file(INSTALL "${LICENSE_PATH}" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}" RENAME copyright)