# The printing package's own pdfium download step breaks when the project path
# contains spaces. This does the same download, with the same pinned checksum,
# and hands the package the unpacked folder.
string(REPLACE "windows-" "" _arch "${FLUTTER_TARGET_PLATFORM}")
if(NOT _arch STREQUAL "x64" AND NOT _arch STREQUAL "")
  return()
endif()
set(_hash "8e900c3e5103ae9a3aa7800653e804575c687d132fcfb4deda7bb2ce04aca8d2")
set(_archive "${CMAKE_BINARY_DIR}/pdfium-win-x64-5200-asset.tgz")
set(_dir "${CMAKE_BINARY_DIR}/pdfium-5200")

if(NOT EXISTS "${_dir}/PDFiumConfig.cmake")
  set(_found "")
  if(EXISTS "${_archive}")
    file(SHA256 "${_archive}" _found)
  endif()
  if(NOT _found STREQUAL _hash)
    file(DOWNLOAD
      "https://github.com/bblanchon/pdfium-binaries/releases/download/chromium/5200/pdfium-win-x64.tgz"
      "${_archive}" TLS_VERIFY ON TIMEOUT 180 EXPECTED_HASH "SHA256=${_hash}")
  endif()
  file(ARCHIVE_EXTRACT INPUT "${_archive}" DESTINATION "${_dir}")
endif()
set(PRINTING_PDFIUM_DIR "${_dir}" CACHE PATH "Unpacked pdfium" FORCE)
