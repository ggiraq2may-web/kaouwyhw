#define PY_SSIZE_T_CLEAN
#if __has_include(<Python/Python.h>)
#include <Python/Python.h>
#else
#include <Python.h>
#endif
#import "TeleHost.h"
#import <Security/Security.h>
static NSMutableArray<NSData *> *queue;
static KEvent emit;
static NSDictionary *query() {
    return @{
        (__bridge id)kSecClass : (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService : NSBundle.mainBundle.bundleIdentifier,
        (__bridge id)kSecAttrAccount : @"telegram.voice.session"
    };
}
static PyObject *readSession(PyObject *, PyObject *) {
    @autoreleasepool {
        NSMutableDictionary *q = [query() mutableCopy];
        q[(__bridge id)kSecReturnData] = @YES;
        CFTypeRef item = NULL;
        OSStatus s = SecItemCopyMatching((__bridge CFDictionaryRef)q, &item);
        if (s == errSecItemNotFound)
            Py_RETURN_NONE;
        if (s != errSecSuccess)
            return PyErr_Format(PyExc_RuntimeError, "Keychain unavailable");
        NSData *data = CFBridgingRelease(item);
        return PyUnicode_DecodeUTF8((const char *)data.bytes, data.length, "strict");
    }
}
static PyObject *persist(PyObject *, PyObject *value) {
    @autoreleasepool {
        const char *str = PyUnicode_AsUTF8(value);
        if (!str)
            return NULL;
        NSMutableDictionary *q = [query() mutableCopy];
        OSStatus s;
        if (!*str) {
            s = SecItemDelete((__bridge CFDictionaryRef)q);
            return PyBool_FromLong(s == errSecSuccess || s == errSecItemNotFound);
        }
        NSDictionary *attrs = @{
            (__bridge id)kSecValueData : [NSData dataWithBytes:str length:strlen(str)],
            (__bridge id)kSecAttrAccessible : (__bridge id)kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        };
        s = SecItemUpdate((__bridge CFDictionaryRef)q, (__bridge CFDictionaryRef)attrs);
        if (s == errSecItemNotFound) {
            [q addEntriesFromDictionary:attrs];
            s = SecItemAdd((__bridge CFDictionaryRef)q, NULL);
        }
        return PyBool_FromLong(s == errSecSuccess);
    }
}
static PyObject *pop(PyObject *, PyObject *) {
    @autoreleasepool {
        NSData *d = nil;
        @synchronized(queue) {
            if (queue.count) {
                d = queue.firstObject;
                [queue removeObjectAtIndex:0];
            }
        }
        if (!d)
            Py_RETURN_NONE;
        return PyUnicode_DecodeUTF8((const char *)d.bytes, d.length, "strict");
    }
}
static PyObject *sendEvent(PyObject *, PyObject *value) {
    @autoreleasepool {
        Py_ssize_t size = 0;
        const char *str = PyUnicode_AsUTF8AndSize(value, &size);
        if (!str)
            return NULL;
        NSData *data = [NSData dataWithBytes:str length:size];
        NSDictionary *msg = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if ([msg isKindOfClass:NSDictionary.class])
            dispatch_async(dispatch_get_main_queue(), ^{
              emit(msg);
            });
        Py_RETURN_NONE;
    }
}
static PyMethodDef methods[] = {{"pop", pop, METH_NOARGS, NULL},
                                {"emit", sendEvent, METH_O, NULL},
                                {"load", readSession, METH_NOARGS, NULL},
                                {"save", persist, METH_O, NULL},
                                {NULL, NULL, 0, NULL}};
static PyModuleDef module = {PyModuleDef_HEAD_INIT, "_kro", NULL, -1, methods};
static PyObject *initModule() { return PyModule_Create(&module); }
static BOOL pythonMain() {
    PyPreConfig pre;
    PyPreConfig_InitIsolatedConfig(&pre);
    pre.utf8_mode = 1;
    if (PyImport_AppendInittab("_kro", initModule) < 0 || PyStatus_Exception(Py_PreInitialize(&pre)))
        return NO;
    PyConfig c;
    PyConfig_InitIsolatedConfig(&c);
    c.buffered_stdio = 0;
    c.write_bytecode = 0;
    c.install_signal_handlers = 0;
    c.site_import = 1;
    NSString *home = [NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:@"python"];
    PyStatus status = PyConfig_SetBytesString(&c, &c.home, home.fileSystemRepresentation);
    if (!PyStatus_Exception(status))
        status = Py_InitializeFromConfig(&c);
    PyConfig_Clear(&c);
    if (PyStatus_Exception(status))
        return NO;
    NSString *path = [NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:@"app"];
    PyObject *dir = PyUnicode_FromString(path.fileSystemRepresentation);
    if (!dir)
        return NO;
    NSString *lib = [home stringByAppendingPathComponent:@"lib/python3.14/site-packages"];
    PyObject *packages = PyUnicode_FromString(lib.fileSystemRepresentation);
    if (!packages) {
        Py_DECREF(dir);
        return NO;
    }
    PyList_Insert(PySys_GetObject("path"), 0, packages);
    Py_DECREF(packages);
    PyList_Insert(PySys_GetObject("path"), 0, dir);
    Py_DECREF(dir);
    PyObject *mod = PyImport_ImportModule("telegram_voice");
    if (!mod) {
        PyErr_Clear();
        return NO;
    }
    PyObject *result = PyObject_CallMethod(mod, "main", NULL);
    Py_DECREF(mod);
    if (!result) {
        PyErr_Clear();
        return NO;
    }
    Py_DECREF(result);
    return YES;
}
@implementation TeleHost
+ (NSDictionary *)credentials {
    NSDictionary *cfg = NSBundle.mainBundle.infoDictionary;
    if ([cfg[@"ApiID"] integerValue] > 0 && [cfg[@"ApiHash"] length] == 32)
        return @{@"apiID" : cfg[@"ApiID"], @"apiHash" : cfg[@"ApiHash"]};
    NSMutableDictionary *q = [query() mutableCopy];
    q[(__bridge id)kSecAttrAccount] = @"telegram.application";
    q[(__bridge id)kSecReturnData] = @YES;
    CFTypeRef result = NULL;
    if (SecItemCopyMatching((__bridge CFDictionaryRef)q, &result) != errSecSuccess)
        return nil;
    NSData *data = CFBridgingRelease(result);
    return [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
}
+ (BOOL)configure:(NSDictionary *)pair {
    NSMutableDictionary *q = [query() mutableCopy];
    q[(__bridge id)kSecAttrAccount] = @"telegram.application";
    if (!pair) {
        OSStatus result = SecItemDelete((__bridge CFDictionaryRef)q);
        return result == errSecSuccess || result == errSecItemNotFound;
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:pair options:0 error:nil];
    if (!data)
        return NO;
    NSDictionary *attrs = @{
        (__bridge id)kSecValueData : data,
        (__bridge id)kSecAttrAccessible : (__bridge id)kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    };
    OSStatus result = SecItemUpdate((__bridge CFDictionaryRef)q, (__bridge CFDictionaryRef)attrs);
    if (result == errSecItemNotFound) {
        [q addEntriesFromDictionary:attrs];
        result = SecItemAdd((__bridge CFDictionaryRef)q, NULL);
    }
    return result == errSecSuccess;
}
+ (void)launch:(KEvent)sink {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
      queue = [NSMutableArray new];
      emit = [sink copy];
      [NSThread detachNewThreadWithBlock:^{
        @autoreleasepool {
            if (!pythonMain())
                dispatch_async(dispatch_get_main_queue(), ^{
                  emit(@{
                      @"event" : @"notice",
                      @"text" : @"تعذّر تشغيل Telethon. راجع حزمة Python في بناء التطبيق."
                  });
                });
        }
      }];
    });
}
+ (void)send:(NSDictionary *)command {
    NSData *d = [NSJSONSerialization dataWithJSONObject:command options:0 error:nil];
    @synchronized(queue) {
        if (d)
            [queue addObject:d];
    }
}
@end
