# SNOWFIELD iOS-App – gebaut mit der ios-cmake-Toolchain (leetal/ios-cmake 4.6.1)
# cmake -S ios -B build -G Xcode -DCMAKE_TOOLCHAIN_FILE=ios/cmake/ios.toolchain.cmake -DPLATFORM=OS64 -DDEPLOYMENT_TARGET=15.0
cmake_minimum_required(VERSION 3.20)
project(Snowfield LANGUAGES C OBJC)

set(APP_NAME "Snowfield")
set(APP_BUNDLE_ID "de.snowfield.game" CACHE STRING "Bundle-ID der App")
set(APP_VERSION "1.0" CACHE STRING "Version")
set(APP_BUILD "1" CACHE STRING "Build-Nummer")

add_executable(Snowfield MACOSX_BUNDLE src/main.m Assets.xcassets)
set_source_files_properties(Assets.xcassets PROPERTIES MACOSX_PACKAGE_LOCATION Resources)

set_target_properties(Snowfield PROPERTIES
  OUTPUT_NAME "Snowfield"
  MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_SOURCE_DIR}/Info.plist.in"
  MACOSX_BUNDLE_GUI_IDENTIFIER "${APP_BUNDLE_ID}"
  MACOSX_BUNDLE_BUNDLE_NAME "${APP_NAME}"
  MACOSX_BUNDLE_SHORT_VERSION_STRING "${APP_VERSION}"
  MACOSX_BUNDLE_BUNDLE_VERSION "${APP_BUILD}"
  XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER "${APP_BUNDLE_ID}"
  XCODE_ATTRIBUTE_ASSETCATALOG_COMPILER_APPICON_NAME "AppIcon"
  XCODE_ATTRIBUTE_TARGETED_DEVICE_FAMILY "1,2"
  XCODE_ATTRIBUTE_CLANG_ENABLE_OBJC_ARC "YES"
  XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET "15.0"
  XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED "NO"
  XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED "NO"
  XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY ""
  XCODE_ATTRIBUTE_ENABLE_BITCODE "NO"
)
target_compile_options(Snowfield PRIVATE -fobjc-arc)
target_link_libraries(Snowfield PRIVATE "-framework UIKit" "-framework WebKit" "-framework AVFoundation" "-framework Foundation" "-framework CoreGraphics" "-framework QuartzCore")

# Das komplette Spiel (index.html + vendor/) in die App kopieren
add_custom_command(TARGET Snowfield POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_directory "${CMAKE_CURRENT_SOURCE_DIR}/game" "$<TARGET_BUNDLE_DIR:Snowfield>/game"
  COMMENT "Spieldateien in die App kopieren")
