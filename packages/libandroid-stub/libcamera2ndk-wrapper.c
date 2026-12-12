#define __ANDROID_UNAVAILABLE_SYMBOLS_ARE_WEAK__

#include "platform-ns.h"

#include <dlfcn.h>
#include <jni.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>

#include <camera/NdkCameraCaptureSession.h>
#include <camera/NdkCameraDevice.h>
#include <camera/NdkCameraError.h>
#include <camera/NdkCameraManager.h>
#include <camera/NdkCameraMetadata.h>
#include <camera/NdkCaptureRequest.h>

#ifdef __LP64__
#define LIB "/system/lib64/libcamera2ndk.so"
#else
#define LIB "/system/lib/libcamera2ndk.so"
#endif

#define FUNCTIONS(f) \
    f(ACameraCaptureSession_close) \
    f(ACameraCaptureSession_getDevice) \
    f(ACameraCaptureSession_capture) \
    f(ACameraCaptureSession_setRepeatingRequest) \
    f(ACameraCaptureSession_stopRepeating) \
    f(ACameraCaptureSession_abortCaptures) \
    f(ACameraCaptureSession_updateSharedOutput) \
    f(ACameraCaptureSession_logicalCamera_capture) \
    f(ACameraCaptureSession_logicalCamera_setRepeatingRequest) \
    f(ACameraCaptureSession_captureV2) \
    f(ACameraCaptureSession_setRepeatingRequestV2) \
    f(ACameraCaptureSession_logicalCamera_captureV2) \
    f(ACameraCaptureSession_logicalCamera_setRepeatingRequestV2) \
    f(ACameraCaptureSession_setWindowPreparedCallback) \
    f(ACameraCaptureSession_prepareWindow) \
    f(ACameraCaptureSessionShared_startStreaming) \
    f(ACameraCaptureSessionShared_logicalCamera_startStreaming) \
    f(ACameraCaptureSessionShared_stopStreaming) \
    f(ACameraDevice_close) \
    f(ACameraDevice_getId) \
    f(ACameraDevice_createCaptureRequest) \
    f(ACaptureSessionOutputContainer_create) \
    f(ACaptureSessionOutputContainer_free) \
    f(ACaptureSessionOutput_create) \
    f(ACaptureSessionOutput_free) \
    f(ACaptureSessionOutputContainer_add) \
    f(ACaptureSessionOutputContainer_remove) \
    f(ACameraDevice_createCaptureSession) \
    f(ACaptureSessionSharedOutput_create) \
    f(ACaptureSessionSharedOutput_add) \
    f(ACaptureSessionSharedOutput_remove) \
    f(ACameraDevice_createCaptureSessionWithSessionParameters) \
    f(ACaptureSessionPhysicalOutput_create) \
    f(ACameraDevice_createCaptureRequest_withPhysicalIds) \
    f(ACameraDevice_isSessionConfigurationSupported) \
    f(ACameraManager_create) \
    f(ACameraManager_delete) \
    f(ACameraManager_getCameraIdList) \
    f(ACameraManager_deleteCameraIdList) \
    f(ACameraManager_registerAvailabilityCallback) \
    f(ACameraManager_unregisterAvailabilityCallback) \
    f(ACameraManager_getCameraCharacteristics) \
    f(ACameraManager_openCamera) \
    f(ACameraManager_openSharedCamera) \
    f(ACameraManager_registerExtendedAvailabilityCallback) \
    f(ACameraManager_unregisterExtendedAvailabilityCallback) \
    f(ACameraManager_isCameraDeviceSharingSupported) \
    f(ACameraMetadata_getConstEntry) \
    f(ACameraMetadata_getAllTags) \
    f(ACameraMetadata_getTagFromName) \
    f(ACameraMetadata_copy) \
    f(ACameraMetadata_free) \
    f(ACameraMetadata_isLogicalMultiCamera) \
    f(ACameraMetadata_fromCameraMetadata) \
    f(ACameraOutputTarget_create) \
    f(ACameraOutputTarget_free) \
    f(ACaptureRequest_addTarget) \
    f(ACaptureRequest_removeTarget) \
    f(ACaptureRequest_getConstEntry) \
    f(ACaptureRequest_getAllTags) \
    f(ACaptureRequest_setEntry_u8) \
    f(ACaptureRequest_setEntry_i32) \
    f(ACaptureRequest_setEntry_float) \
    f(ACaptureRequest_setEntry_i64) \
    f(ACaptureRequest_setEntry_double) \
    f(ACaptureRequest_setEntry_rational) \
    f(ACaptureRequest_free) \
    f(ACaptureRequest_setUserContext) \
    f(ACaptureRequest_getUserContext) \
    f(ACaptureRequest_getConstEntry_physicalCamera) \
    f(ACaptureRequest_setEntry_physicalCamera_u8) \
    f(ACaptureRequest_setEntry_physicalCamera_i32) \
    f(ACaptureRequest_setEntry_physicalCamera_float) \
    f(ACaptureRequest_setEntry_physicalCamera_i64) \
    f(ACaptureRequest_setEntry_physicalCamera_double) \
    f(ACaptureRequest_setEntry_physicalCamera_rational)

#define STUB(s) __typeof__(s)* s;
static struct {
    FUNCTIONS(STUB)
} stubs;
#undef STUB

static pthread_once_t loaded_once = PTHREAD_ONCE_INIT;

static void load_stubs(void) {
    void* handle = platform_dlopen(LIB, RTLD_LOCAL);
    if (!handle)
        handle = platform_dlopen("libcamera2ndk.so", RTLD_LOCAL);
    // Nothing bad happened, normal case for termux-docker.
    if (!handle)
        return;

#define LOAD(s) stubs.s = dlsym(handle, #s);
    FUNCTIONS(LOAD)
#undef LOAD
}

static inline void ensure_loaded(void) {
    pthread_once(&loaded_once, load_stubs);
}

#define CALL(f, def, ...) ensure_loaded(); if (!stubs.f) return def; else return (stubs.f)(__VA_ARGS__)
#define CALL_VOID(f, ...) ensure_loaded(); if (!stubs.f) return; else (stubs.f)(__VA_ARGS__)

void ACameraCaptureSession_close(ACameraCaptureSession* session) {
    CALL_VOID(ACameraCaptureSession_close, session);
}

camera_status_t ACameraCaptureSession_getDevice(ACameraCaptureSession* session, ACameraDevice** device) {
    CALL(ACameraCaptureSession_getDevice, ACAMERA_ERROR_UNSUPPORTED_OPERATION, session, device);
}

camera_status_t ACameraCaptureSession_capture(
        ACameraCaptureSession* session, ACameraCaptureSession_captureCallbacks* callbacks,
        int numRequests, ACaptureRequest** requests, int* captureSequenceId) {
    CALL(ACameraCaptureSession_capture, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, callbacks, numRequests, requests, captureSequenceId);
}

camera_status_t ACameraCaptureSession_setRepeatingRequest(
        ACameraCaptureSession* session, ACameraCaptureSession_captureCallbacks* callbacks,
        int numRequests, ACaptureRequest** requests, int* captureSequenceId) {
    CALL(ACameraCaptureSession_setRepeatingRequest, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, callbacks, numRequests, requests, captureSequenceId);
}

camera_status_t ACameraCaptureSession_stopRepeating(ACameraCaptureSession* session) {
    CALL(ACameraCaptureSession_stopRepeating, ACAMERA_ERROR_UNSUPPORTED_OPERATION, session);
}

camera_status_t ACameraCaptureSession_abortCaptures(ACameraCaptureSession* session) {
    CALL(ACameraCaptureSession_abortCaptures, ACAMERA_ERROR_UNSUPPORTED_OPERATION, session);
}

camera_status_t ACameraCaptureSession_updateSharedOutput(
        ACameraCaptureSession* session, ACaptureSessionOutput* output) {
    CALL(ACameraCaptureSession_updateSharedOutput, ACAMERA_ERROR_UNSUPPORTED_OPERATION, session, output);
}

camera_status_t ACameraCaptureSession_logicalCamera_capture(
        ACameraCaptureSession* session, ACameraCaptureSession_logicalCamera_captureCallbacks* callbacks,
        int numRequests, ACaptureRequest** requests, int* captureSequenceId) {
    CALL(ACameraCaptureSession_logicalCamera_capture, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, callbacks, numRequests, requests, captureSequenceId);
}

camera_status_t ACameraCaptureSession_logicalCamera_setRepeatingRequest(
        ACameraCaptureSession* session, ACameraCaptureSession_logicalCamera_captureCallbacks* callbacks,
        int numRequests, ACaptureRequest** requests, int* captureSequenceId) {
    CALL(ACameraCaptureSession_logicalCamera_setRepeatingRequest, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, callbacks, numRequests, requests, captureSequenceId);
}

camera_status_t ACameraCaptureSession_captureV2(
        ACameraCaptureSession* session, ACameraCaptureSession_captureCallbacksV2* callbacks,
        int numRequests, ACaptureRequest** requests, int* captureSequenceId) {
    CALL(ACameraCaptureSession_captureV2, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, callbacks, numRequests, requests, captureSequenceId);
}

camera_status_t ACameraCaptureSession_setRepeatingRequestV2(
        ACameraCaptureSession* session, ACameraCaptureSession_captureCallbacksV2* callbacks,
        int numRequests, ACaptureRequest** requests, int* captureSequenceId) {
    CALL(ACameraCaptureSession_setRepeatingRequestV2, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, callbacks, numRequests, requests, captureSequenceId);
}

camera_status_t ACameraCaptureSession_logicalCamera_captureV2(
        ACameraCaptureSession* session, ACameraCaptureSession_logicalCamera_captureCallbacksV2* callbacks,
        int numRequests, ACaptureRequest** requests, int* captureSequenceId) {
    CALL(ACameraCaptureSession_logicalCamera_captureV2, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, callbacks, numRequests, requests, captureSequenceId);
}

camera_status_t ACameraCaptureSession_logicalCamera_setRepeatingRequestV2(
        ACameraCaptureSession* session, ACameraCaptureSession_logicalCamera_captureCallbacksV2* callbacks,
        int numRequests, ACaptureRequest** requests, int* captureSequenceId) {
    CALL(ACameraCaptureSession_logicalCamera_setRepeatingRequestV2, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, callbacks, numRequests, requests, captureSequenceId);
}

camera_status_t ACameraCaptureSession_setWindowPreparedCallback(
        ACameraCaptureSession* session, void* context, ACameraCaptureSession_prepareCallback callback) {
    CALL(ACameraCaptureSession_setWindowPreparedCallback, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         session, context, callback);
}

camera_status_t ACameraCaptureSession_prepareWindow(ACameraCaptureSession* session, ANativeWindow* window) {
    CALL(ACameraCaptureSession_prepareWindow, ACAMERA_ERROR_UNSUPPORTED_OPERATION, session, window);
}

camera_status_t ACameraCaptureSessionShared_startStreaming(
        ACameraCaptureSession* sharedSession, ACameraCaptureSession_captureCallbacksV2* callbacks,
        int numOutputWindows, ANativeWindow** window, int* captureSequenceId) {
    CALL(ACameraCaptureSessionShared_startStreaming, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         sharedSession, callbacks, numOutputWindows, window, captureSequenceId);
}

camera_status_t ACameraCaptureSessionShared_logicalCamera_startStreaming(
        ACameraCaptureSession* sharedSession, ACameraCaptureSession_logicalCamera_captureCallbacksV2* callbacks,
        int numOutputWindows, ANativeWindow** windows, int* captureSequenceId) {
    CALL(ACameraCaptureSessionShared_logicalCamera_startStreaming, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         sharedSession, callbacks, numOutputWindows, windows, captureSequenceId);
}

camera_status_t ACameraCaptureSessionShared_stopStreaming(ACameraCaptureSession* sharedSession) {
    CALL(ACameraCaptureSessionShared_stopStreaming, ACAMERA_ERROR_UNSUPPORTED_OPERATION, sharedSession);
}

camera_status_t ACameraDevice_close(ACameraDevice* device) {
    CALL(ACameraDevice_close, ACAMERA_ERROR_UNSUPPORTED_OPERATION, device);
}

const char* ACameraDevice_getId(const ACameraDevice* device) {
    CALL(ACameraDevice_getId, NULL, device);
}

camera_status_t ACameraDevice_createCaptureRequest(
        const ACameraDevice* device, ACameraDevice_request_template templateId, ACaptureRequest** request) {
    CALL(ACameraDevice_createCaptureRequest, ACAMERA_ERROR_UNSUPPORTED_OPERATION, device, templateId, request);
}

camera_status_t ACaptureSessionOutputContainer_create(ACaptureSessionOutputContainer** container) {
    CALL(ACaptureSessionOutputContainer_create, ACAMERA_ERROR_UNSUPPORTED_OPERATION, container);
}

void ACaptureSessionOutputContainer_free(ACaptureSessionOutputContainer* container) {
    CALL_VOID(ACaptureSessionOutputContainer_free, container);
}

camera_status_t ACaptureSessionOutput_create(ANativeWindow* anw, ACaptureSessionOutput** output) {
    CALL(ACaptureSessionOutput_create, ACAMERA_ERROR_UNSUPPORTED_OPERATION, anw, output);
}

void ACaptureSessionOutput_free(ACaptureSessionOutput* output) {
    CALL_VOID(ACaptureSessionOutput_free, output);
}

camera_status_t ACaptureSessionOutputContainer_add(
        ACaptureSessionOutputContainer* container, const ACaptureSessionOutput* output) {
    CALL(ACaptureSessionOutputContainer_add, ACAMERA_ERROR_UNSUPPORTED_OPERATION, container, output);
}

camera_status_t ACaptureSessionOutputContainer_remove(
        ACaptureSessionOutputContainer* container, const ACaptureSessionOutput* output) {
    CALL(ACaptureSessionOutputContainer_remove, ACAMERA_ERROR_UNSUPPORTED_OPERATION, container, output);
}

camera_status_t ACameraDevice_createCaptureSession(
        ACameraDevice* device, const ACaptureSessionOutputContainer* outputs,
        const ACameraCaptureSession_stateCallbacks* callbacks, ACameraCaptureSession** session) {
    CALL(ACameraDevice_createCaptureSession, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         device, outputs, callbacks, session);
}

camera_status_t ACaptureSessionSharedOutput_create(ANativeWindow* anw, ACaptureSessionOutput** output) {
    CALL(ACaptureSessionSharedOutput_create, ACAMERA_ERROR_UNSUPPORTED_OPERATION, anw, output);
}

camera_status_t ACaptureSessionSharedOutput_add(ACaptureSessionOutput* output, ANativeWindow* anw) {
    CALL(ACaptureSessionSharedOutput_add, ACAMERA_ERROR_UNSUPPORTED_OPERATION, output, anw);
}

camera_status_t ACaptureSessionSharedOutput_remove(ACaptureSessionOutput* output, ANativeWindow* anw) {
    CALL(ACaptureSessionSharedOutput_remove, ACAMERA_ERROR_UNSUPPORTED_OPERATION, output, anw);
}

camera_status_t ACameraDevice_createCaptureSessionWithSessionParameters(
        ACameraDevice* device, const ACaptureSessionOutputContainer* outputs,
        const ACaptureRequest* sessionParameters,
        const ACameraCaptureSession_stateCallbacks* callbacks, ACameraCaptureSession** session) {
    CALL(ACameraDevice_createCaptureSessionWithSessionParameters, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         device, outputs, sessionParameters, callbacks, session);
}

camera_status_t ACaptureSessionPhysicalOutput_create(
        ANativeWindow* anw, const char* physicalId, ACaptureSessionOutput** output) {
    CALL(ACaptureSessionPhysicalOutput_create, ACAMERA_ERROR_UNSUPPORTED_OPERATION, anw, physicalId, output);
}

camera_status_t ACameraDevice_createCaptureRequest_withPhysicalIds(
        const ACameraDevice* device, ACameraDevice_request_template templateId,
        const ACameraIdList* physicalIdList, ACaptureRequest** request) {
    CALL(ACameraDevice_createCaptureRequest_withPhysicalIds, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         device, templateId, physicalIdList, request);
}

camera_status_t ACameraDevice_isSessionConfigurationSupported(
        const ACameraDevice* device, const ACaptureSessionOutputContainer* sessionOutputContainer) {
    CALL(ACameraDevice_isSessionConfigurationSupported, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         device, sessionOutputContainer);
}

ACameraManager* ACameraManager_create(void) {
    CALL(ACameraManager_create, NULL);
}

void ACameraManager_delete(ACameraManager* manager) {
    CALL_VOID(ACameraManager_delete, manager);
}

camera_status_t ACameraManager_getCameraIdList(ACameraManager* manager, ACameraIdList** cameraIdList) {
    CALL(ACameraManager_getCameraIdList, ACAMERA_ERROR_UNSUPPORTED_OPERATION, manager, cameraIdList);
}

void ACameraManager_deleteCameraIdList(ACameraIdList* cameraIdList) {
    CALL_VOID(ACameraManager_deleteCameraIdList, cameraIdList);
}

camera_status_t ACameraManager_registerAvailabilityCallback(
        ACameraManager* manager, const ACameraManager_AvailabilityCallbacks* callback) {
    CALL(ACameraManager_registerAvailabilityCallback, ACAMERA_ERROR_UNSUPPORTED_OPERATION, manager, callback);
}

camera_status_t ACameraManager_unregisterAvailabilityCallback(
        ACameraManager* manager, const ACameraManager_AvailabilityCallbacks* callback) {
    CALL(ACameraManager_unregisterAvailabilityCallback, ACAMERA_ERROR_UNSUPPORTED_OPERATION, manager, callback);
}

camera_status_t ACameraManager_getCameraCharacteristics(
        ACameraManager* manager, const char* cameraId, ACameraMetadata** characteristics) {
    CALL(ACameraManager_getCameraCharacteristics, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         manager, cameraId, characteristics);
}

camera_status_t ACameraManager_openCamera(
        ACameraManager* manager, const char* cameraId,
        ACameraDevice_StateCallbacks* callback, ACameraDevice** device) {
    CALL(ACameraManager_openCamera, ACAMERA_ERROR_UNSUPPORTED_OPERATION, manager, cameraId, callback, device);
}

camera_status_t ACameraManager_openSharedCamera(
        ACameraManager* manager, const char* cameraId,
        ACameraDevice_StateCallbacks* callback, ACameraDevice** device, bool* isPrimaryClient) {
    CALL(ACameraManager_openSharedCamera, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         manager, cameraId, callback, device, isPrimaryClient);
}

camera_status_t ACameraManager_registerExtendedAvailabilityCallback(
        ACameraManager* manager, const ACameraManager_ExtendedAvailabilityCallbacks* callback) {
    CALL(ACameraManager_registerExtendedAvailabilityCallback, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         manager, callback);
}

camera_status_t ACameraManager_unregisterExtendedAvailabilityCallback(
        ACameraManager* manager, const ACameraManager_ExtendedAvailabilityCallbacks* callback) {
    CALL(ACameraManager_unregisterExtendedAvailabilityCallback, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         manager, callback);
}

camera_status_t ACameraManager_isCameraDeviceSharingSupported(
        ACameraManager* manager, const char* cameraId, bool* isSharingSupported) {
    CALL(ACameraManager_isCameraDeviceSharingSupported, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         manager, cameraId, isSharingSupported);
}

camera_status_t ACameraMetadata_getConstEntry(
        const ACameraMetadata* metadata, uint32_t tag, ACameraMetadata_const_entry* entry) {
    CALL(ACameraMetadata_getConstEntry, ACAMERA_ERROR_UNSUPPORTED_OPERATION, metadata, tag, entry);
}

camera_status_t ACameraMetadata_getAllTags(
        const ACameraMetadata* metadata, int32_t* numEntries, const uint32_t** tags) {
    CALL(ACameraMetadata_getAllTags, ACAMERA_ERROR_UNSUPPORTED_OPERATION, metadata, numEntries, tags);
}

camera_status_t ACameraMetadata_getTagFromName(
        const ACameraMetadata* metadata, const char* name, uint32_t* tag) {
    CALL(ACameraMetadata_getTagFromName, ACAMERA_ERROR_UNSUPPORTED_OPERATION, metadata, name, tag);
}

ACameraMetadata* ACameraMetadata_copy(const ACameraMetadata* src) {
    CALL(ACameraMetadata_copy, NULL, src);
}

void ACameraMetadata_free(ACameraMetadata* metadata) {
    CALL_VOID(ACameraMetadata_free, metadata);
}

bool ACameraMetadata_isLogicalMultiCamera(
        const ACameraMetadata* staticMetadata, size_t* numPhysicalCameras,
        const char* const** physicalCameraIds) {
    CALL(ACameraMetadata_isLogicalMultiCamera, false, staticMetadata, numPhysicalCameras, physicalCameraIds);
}

ACameraMetadata* ACameraMetadata_fromCameraMetadata(JNIEnv* env, jobject cameraMetadata) {
    CALL(ACameraMetadata_fromCameraMetadata, NULL, env, cameraMetadata);
}

camera_status_t ACameraOutputTarget_create(ANativeWindow* window, ACameraOutputTarget** output) {
    CALL(ACameraOutputTarget_create, ACAMERA_ERROR_UNSUPPORTED_OPERATION, window, output);
}

void ACameraOutputTarget_free(ACameraOutputTarget* output) {
    CALL_VOID(ACameraOutputTarget_free, output);
}

camera_status_t ACaptureRequest_addTarget(ACaptureRequest* request, const ACameraOutputTarget* output) {
    CALL(ACaptureRequest_addTarget, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, output);
}

camera_status_t ACaptureRequest_removeTarget(ACaptureRequest* request, const ACameraOutputTarget* output) {
    CALL(ACaptureRequest_removeTarget, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, output);
}

camera_status_t ACaptureRequest_getConstEntry(
        const ACaptureRequest* request, uint32_t tag, ACameraMetadata_const_entry* entry) {
    CALL(ACaptureRequest_getConstEntry, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, tag, entry);
}

camera_status_t ACaptureRequest_getAllTags(
        const ACaptureRequest* request, int32_t* numTags, const uint32_t** tags) {
    CALL(ACaptureRequest_getAllTags, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, numTags, tags);
}

camera_status_t ACaptureRequest_setEntry_u8(
        ACaptureRequest* request, uint32_t tag, uint32_t count, const uint8_t* data) {
    CALL(ACaptureRequest_setEntry_u8, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_i32(
        ACaptureRequest* request, uint32_t tag, uint32_t count, const int32_t* data) {
    CALL(ACaptureRequest_setEntry_i32, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_float(
        ACaptureRequest* request, uint32_t tag, uint32_t count, const float* data) {
    CALL(ACaptureRequest_setEntry_float, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_i64(
        ACaptureRequest* request, uint32_t tag, uint32_t count, const int64_t* data) {
    CALL(ACaptureRequest_setEntry_i64, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_double(
        ACaptureRequest* request, uint32_t tag, uint32_t count, const double* data) {
    CALL(ACaptureRequest_setEntry_double, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_rational(
        ACaptureRequest* request, uint32_t tag, uint32_t count, const ACameraMetadata_rational* data) {
    CALL(ACaptureRequest_setEntry_rational, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, tag, count, data);
}

void ACaptureRequest_free(ACaptureRequest* request) {
    CALL_VOID(ACaptureRequest_free, request);
}

camera_status_t ACaptureRequest_setUserContext(ACaptureRequest* request, void* context) {
    CALL(ACaptureRequest_setUserContext, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, context);
}

camera_status_t ACaptureRequest_getUserContext(const ACaptureRequest* request, void** context) {
    CALL(ACaptureRequest_getUserContext, ACAMERA_ERROR_UNSUPPORTED_OPERATION, request, context);
}

camera_status_t ACaptureRequest_getConstEntry_physicalCamera(
        const ACaptureRequest* request, const char* physicalId, uint32_t tag, ACameraMetadata_const_entry* entry) {
    CALL(ACaptureRequest_getConstEntry_physicalCamera, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         request, physicalId, tag, entry);
}

camera_status_t ACaptureRequest_setEntry_physicalCamera_u8(
        ACaptureRequest* request, const char* physicalId, uint32_t tag, uint32_t count, const uint8_t* data) {
    CALL(ACaptureRequest_setEntry_physicalCamera_u8, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         request, physicalId, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_physicalCamera_i32(
        ACaptureRequest* request, const char* physicalId, uint32_t tag, uint32_t count, const int32_t* data) {
    CALL(ACaptureRequest_setEntry_physicalCamera_i32, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         request, physicalId, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_physicalCamera_float(
        ACaptureRequest* request, const char* physicalId, uint32_t tag, uint32_t count, const float* data) {
    CALL(ACaptureRequest_setEntry_physicalCamera_float, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         request, physicalId, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_physicalCamera_i64(
        ACaptureRequest* request, const char* physicalId, uint32_t tag, uint32_t count, const int64_t* data) {
    CALL(ACaptureRequest_setEntry_physicalCamera_i64, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         request, physicalId, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_physicalCamera_double(
        ACaptureRequest* request, const char* physicalId, uint32_t tag, uint32_t count, const double* data) {
    CALL(ACaptureRequest_setEntry_physicalCamera_double, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         request, physicalId, tag, count, data);
}

camera_status_t ACaptureRequest_setEntry_physicalCamera_rational(
        ACaptureRequest* request, const char* physicalId, uint32_t tag, uint32_t count,
        const ACameraMetadata_rational* data) {
    CALL(ACaptureRequest_setEntry_physicalCamera_rational, ACAMERA_ERROR_UNSUPPORTED_OPERATION,
         request, physicalId, tag, count, data);
}
