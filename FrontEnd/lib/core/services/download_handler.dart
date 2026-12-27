// THIS FILE WILL PREVENT COMPILE TIME ERRORS,
// WHICH OCCURS BECAUSE OF PLATFORM DEPENDENT IMPORTS...

export 'download_handler/download_handler_web.dart'
    if (dart.library.io) 'download_handler/download_handler_app.dart'
    if (dart.library.js_interop) 'download_handler/download_handler_web.dart';
