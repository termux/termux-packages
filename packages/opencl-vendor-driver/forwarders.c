/* Auto-generated typed forwarders for the OpenCL API (cl.h, cl_gl.h, cl_egl.h).
 * Each entry resolves lazily from the vendor handle obtained from
 * opencl_sphal_handle(), which loads the vendor ICD into the sphal namespace.
 * Regenerate with gen-forwarders.py when opencl-headers changes. */
#define _GNU_SOURCE
#include <CL/cl.h>
#include <CL/cl_gl.h>
#include <CL/cl_egl.h>
#include <dlfcn.h>

extern void *opencl_sphal_handle(void);

__attribute__((visibility("default"))) cl_int clBuildProgram(cl_program program, cl_uint num_devices, const cl_device_id * device_list, const char * options, void (CL_CALLBACK *pfn_notify)(cl_program program, void * user_data), void * user_data) {
    typedef cl_int (*fn_t)(cl_program, cl_uint, const cl_device_id *, const char *, void (CL_CALLBACK *)(cl_program program, void * user_data), void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clBuildProgram");
    return f(program, num_devices, device_list, options, pfn_notify, user_data);
}
__attribute__((visibility("default"))) cl_kernel clCloneKernel(cl_kernel source_kernel, cl_int* errcode_ret) {
    typedef cl_kernel (*fn_t)(cl_kernel, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCloneKernel");
    return f(source_kernel, errcode_ret);
}
__attribute__((visibility("default"))) cl_int clCompileProgram(cl_program program, cl_uint num_devices, const cl_device_id * device_list, const char * options, cl_uint num_input_headers, const cl_program * input_headers, const char ** header_include_names, void (CL_CALLBACK *pfn_notify)(cl_program program, void * user_data), void * user_data) {
    typedef cl_int (*fn_t)(cl_program, cl_uint, const cl_device_id *, const char *, cl_uint, const cl_program *, const char **, void (CL_CALLBACK *)(cl_program program, void * user_data), void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCompileProgram");
    return f(program, num_devices, device_list, options, num_input_headers, input_headers, header_include_names, pfn_notify, user_data);
}
__attribute__((visibility("default"))) cl_mem clCreateBuffer(cl_context context, cl_mem_flags flags, size_t size, void * host_ptr, cl_int * errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, size_t, void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateBuffer");
    return f(context, flags, size, host_ptr, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateBufferWithProperties(cl_context context, const cl_mem_properties * properties, cl_mem_flags flags, size_t size, void * host_ptr, cl_int * errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, const cl_mem_properties *, cl_mem_flags, size_t, void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateBufferWithProperties");
    return f(context, properties, flags, size, host_ptr, errcode_ret);
}
__attribute__((visibility("default"))) cl_command_queue clCreateCommandQueue(cl_context context, cl_device_id device, cl_command_queue_properties properties, cl_int * errcode_ret) {
    typedef cl_command_queue (*fn_t)(cl_context, cl_device_id, cl_command_queue_properties, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateCommandQueue");
    return f(context, device, properties, errcode_ret);
}
__attribute__((visibility("default"))) cl_command_queue clCreateCommandQueueWithProperties(cl_context context, cl_device_id device, const cl_queue_properties * properties, cl_int * errcode_ret) {
    typedef cl_command_queue (*fn_t)(cl_context, cl_device_id, const cl_queue_properties *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateCommandQueueWithProperties");
    return f(context, device, properties, errcode_ret);
}
__attribute__((visibility("default"))) cl_context clCreateContext(const cl_context_properties * properties, cl_uint num_devices, const cl_device_id * devices, void (CL_CALLBACK *pfn_notify)(const char * errinfo, const void * private_info, size_t cb, void * user_data), void * user_data, cl_int * errcode_ret) {
    typedef cl_context (*fn_t)(const cl_context_properties *, cl_uint, const cl_device_id *, void (CL_CALLBACK *)(const char * errinfo, const void * private_info, size_t cb, void * user_data), void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateContext");
    return f(properties, num_devices, devices, pfn_notify, user_data, errcode_ret);
}
__attribute__((visibility("default"))) cl_context clCreateContextFromType(const cl_context_properties * properties, cl_device_type device_type, void (CL_CALLBACK *pfn_notify)(const char * errinfo, const void * private_info, size_t cb, void * user_data), void * user_data, cl_int * errcode_ret) {
    typedef cl_context (*fn_t)(const cl_context_properties *, cl_device_type, void (CL_CALLBACK *)(const char * errinfo, const void * private_info, size_t cb, void * user_data), void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateContextFromType");
    return f(properties, device_type, pfn_notify, user_data, errcode_ret);
}
__attribute__((visibility("default"))) cl_event clCreateEventFromEGLSyncKHR(cl_context context, CLeglSyncKHR sync, CLeglDisplayKHR display, cl_int* errcode_ret) {
    typedef cl_event (*fn_t)(cl_context, CLeglSyncKHR, CLeglDisplayKHR, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateEventFromEGLSyncKHR");
    return f(context, sync, display, errcode_ret);
}
__attribute__((visibility("default"))) cl_event clCreateEventFromGLsyncKHR(cl_context context, cl_GLsync sync, cl_int* errcode_ret) {
    typedef cl_event (*fn_t)(cl_context, cl_GLsync, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateEventFromGLsyncKHR");
    return f(context, sync, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateFromEGLImageKHR(cl_context context, CLeglDisplayKHR egldisplay, CLeglImageKHR eglimage, cl_mem_flags flags, const cl_egl_image_properties_khr* properties, cl_int* errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, CLeglDisplayKHR, CLeglImageKHR, cl_mem_flags, const cl_egl_image_properties_khr*, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateFromEGLImageKHR");
    return f(context, egldisplay, eglimage, flags, properties, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateFromGLBuffer(cl_context context, cl_mem_flags flags, cl_GLuint bufobj, cl_int* errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, cl_GLuint, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateFromGLBuffer");
    return f(context, flags, bufobj, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateFromGLRenderbuffer(cl_context context, cl_mem_flags flags, cl_GLuint renderbuffer, cl_int* errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, cl_GLuint, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateFromGLRenderbuffer");
    return f(context, flags, renderbuffer, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateFromGLTexture(cl_context context, cl_mem_flags flags, cl_GLenum target, cl_GLint miplevel, cl_GLuint texture, cl_int* errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, cl_GLenum, cl_GLint, cl_GLuint, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateFromGLTexture");
    return f(context, flags, target, miplevel, texture, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateFromGLTexture2D(cl_context context, cl_mem_flags flags, cl_GLenum target, cl_GLint miplevel, cl_GLuint texture, cl_int* errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, cl_GLenum, cl_GLint, cl_GLuint, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateFromGLTexture2D");
    return f(context, flags, target, miplevel, texture, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateFromGLTexture3D(cl_context context, cl_mem_flags flags, cl_GLenum target, cl_GLint miplevel, cl_GLuint texture, cl_int* errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, cl_GLenum, cl_GLint, cl_GLuint, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateFromGLTexture3D");
    return f(context, flags, target, miplevel, texture, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateImage(cl_context context, cl_mem_flags flags, const cl_image_format * image_format, const cl_image_desc * image_desc, void * host_ptr, cl_int * errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, const cl_image_format *, const cl_image_desc *, void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateImage");
    return f(context, flags, image_format, image_desc, host_ptr, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateImage2D(cl_context context, cl_mem_flags flags, const cl_image_format * image_format, size_t image_width, size_t image_height, size_t image_row_pitch, void * host_ptr, cl_int * errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, const cl_image_format *, size_t, size_t, size_t, void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateImage2D");
    return f(context, flags, image_format, image_width, image_height, image_row_pitch, host_ptr, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateImage3D(cl_context context, cl_mem_flags flags, const cl_image_format * image_format, size_t image_width, size_t image_height, size_t image_depth, size_t image_row_pitch, size_t image_slice_pitch, void * host_ptr, cl_int * errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, const cl_image_format *, size_t, size_t, size_t, size_t, size_t, void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateImage3D");
    return f(context, flags, image_format, image_width, image_height, image_depth, image_row_pitch, image_slice_pitch, host_ptr, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateImageWithProperties(cl_context context, const cl_mem_properties * properties, cl_mem_flags flags, const cl_image_format * image_format, const cl_image_desc * image_desc, void * host_ptr, cl_int * errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, const cl_mem_properties *, cl_mem_flags, const cl_image_format *, const cl_image_desc *, void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateImageWithProperties");
    return f(context, properties, flags, image_format, image_desc, host_ptr, errcode_ret);
}
__attribute__((visibility("default"))) cl_kernel clCreateKernel(cl_program program, const char * kernel_name, cl_int * errcode_ret) {
    typedef cl_kernel (*fn_t)(cl_program, const char *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateKernel");
    return f(program, kernel_name, errcode_ret);
}
__attribute__((visibility("default"))) cl_int clCreateKernelsInProgram(cl_program program, cl_uint num_kernels, cl_kernel * kernels, cl_uint * num_kernels_ret) {
    typedef cl_int (*fn_t)(cl_program, cl_uint, cl_kernel *, cl_uint *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateKernelsInProgram");
    return f(program, num_kernels, kernels, num_kernels_ret);
}
__attribute__((visibility("default"))) cl_mem clCreatePipe(cl_context context, cl_mem_flags flags, cl_uint pipe_packet_size, cl_uint pipe_max_packets, const cl_pipe_properties * properties, cl_int * errcode_ret) {
    typedef cl_mem (*fn_t)(cl_context, cl_mem_flags, cl_uint, cl_uint, const cl_pipe_properties *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreatePipe");
    return f(context, flags, pipe_packet_size, pipe_max_packets, properties, errcode_ret);
}
__attribute__((visibility("default"))) cl_program clCreateProgramWithBinary(cl_context context, cl_uint num_devices, const cl_device_id * device_list, const size_t * lengths, const unsigned char ** binaries, cl_int * binary_status, cl_int * errcode_ret) {
    typedef cl_program (*fn_t)(cl_context, cl_uint, const cl_device_id *, const size_t *, const unsigned char **, cl_int *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateProgramWithBinary");
    return f(context, num_devices, device_list, lengths, binaries, binary_status, errcode_ret);
}
__attribute__((visibility("default"))) cl_program clCreateProgramWithBuiltInKernels(cl_context context, cl_uint num_devices, const cl_device_id * device_list, const char * kernel_names, cl_int * errcode_ret) {
    typedef cl_program (*fn_t)(cl_context, cl_uint, const cl_device_id *, const char *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateProgramWithBuiltInKernels");
    return f(context, num_devices, device_list, kernel_names, errcode_ret);
}
__attribute__((visibility("default"))) cl_program clCreateProgramWithIL(cl_context context, const void* il, size_t length, cl_int* errcode_ret) {
    typedef cl_program (*fn_t)(cl_context, const void*, size_t, cl_int*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateProgramWithIL");
    return f(context, il, length, errcode_ret);
}
__attribute__((visibility("default"))) cl_program clCreateProgramWithSource(cl_context context, cl_uint count, const char ** strings, const size_t * lengths, cl_int * errcode_ret) {
    typedef cl_program (*fn_t)(cl_context, cl_uint, const char **, const size_t *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateProgramWithSource");
    return f(context, count, strings, lengths, errcode_ret);
}
__attribute__((visibility("default"))) cl_sampler clCreateSampler(cl_context context, cl_bool normalized_coords, cl_addressing_mode addressing_mode, cl_filter_mode filter_mode, cl_int * errcode_ret) {
    typedef cl_sampler (*fn_t)(cl_context, cl_bool, cl_addressing_mode, cl_filter_mode, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateSampler");
    return f(context, normalized_coords, addressing_mode, filter_mode, errcode_ret);
}
__attribute__((visibility("default"))) cl_sampler clCreateSamplerWithProperties(cl_context context, const cl_sampler_properties * sampler_properties, cl_int * errcode_ret) {
    typedef cl_sampler (*fn_t)(cl_context, const cl_sampler_properties *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateSamplerWithProperties");
    return f(context, sampler_properties, errcode_ret);
}
__attribute__((visibility("default"))) cl_mem clCreateSubBuffer(cl_mem buffer, cl_mem_flags flags, cl_buffer_create_type buffer_create_type, const void * buffer_create_info, cl_int * errcode_ret) {
    typedef cl_mem (*fn_t)(cl_mem, cl_mem_flags, cl_buffer_create_type, const void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateSubBuffer");
    return f(buffer, flags, buffer_create_type, buffer_create_info, errcode_ret);
}
__attribute__((visibility("default"))) cl_int clCreateSubDevices(cl_device_id in_device, const cl_device_partition_property * properties, cl_uint num_devices, cl_device_id * out_devices, cl_uint * num_devices_ret) {
    typedef cl_int (*fn_t)(cl_device_id, const cl_device_partition_property *, cl_uint, cl_device_id *, cl_uint *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateSubDevices");
    return f(in_device, properties, num_devices, out_devices, num_devices_ret);
}
__attribute__((visibility("default"))) cl_event clCreateUserEvent(cl_context context, cl_int * errcode_ret) {
    typedef cl_event (*fn_t)(cl_context, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clCreateUserEvent");
    return f(context, errcode_ret);
}
__attribute__((visibility("default"))) cl_int clEnqueueAcquireEGLObjectsKHR(cl_command_queue command_queue, cl_uint num_objects, const cl_mem* mem_objects, cl_uint num_events_in_wait_list, const cl_event* event_wait_list, cl_event* event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const cl_mem*, cl_uint, const cl_event*, cl_event*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueAcquireEGLObjectsKHR");
    return f(command_queue, num_objects, mem_objects, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueAcquireGLObjects(cl_command_queue command_queue, cl_uint num_objects, const cl_mem* mem_objects, cl_uint num_events_in_wait_list, const cl_event* event_wait_list, cl_event* event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const cl_mem*, cl_uint, const cl_event*, cl_event*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueAcquireGLObjects");
    return f(command_queue, num_objects, mem_objects, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueBarrier(cl_command_queue command_queue) {
    typedef cl_int (*fn_t)(cl_command_queue);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueBarrier");
    return f(command_queue);
}
__attribute__((visibility("default"))) cl_int clEnqueueBarrierWithWaitList(cl_command_queue command_queue, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueBarrierWithWaitList");
    return f(command_queue, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueCopyBuffer(cl_command_queue command_queue, cl_mem src_buffer, cl_mem dst_buffer, size_t src_offset, size_t dst_offset, size_t size, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_mem, size_t, size_t, size_t, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueCopyBuffer");
    return f(command_queue, src_buffer, dst_buffer, src_offset, dst_offset, size, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueCopyBufferRect(cl_command_queue command_queue, cl_mem src_buffer, cl_mem dst_buffer, const size_t * src_origin, const size_t * dst_origin, const size_t * region, size_t src_row_pitch, size_t src_slice_pitch, size_t dst_row_pitch, size_t dst_slice_pitch, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_mem, const size_t *, const size_t *, const size_t *, size_t, size_t, size_t, size_t, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueCopyBufferRect");
    return f(command_queue, src_buffer, dst_buffer, src_origin, dst_origin, region, src_row_pitch, src_slice_pitch, dst_row_pitch, dst_slice_pitch, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueCopyBufferToImage(cl_command_queue command_queue, cl_mem src_buffer, cl_mem dst_image, size_t src_offset, const size_t * dst_origin, const size_t * region, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_mem, size_t, const size_t *, const size_t *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueCopyBufferToImage");
    return f(command_queue, src_buffer, dst_image, src_offset, dst_origin, region, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueCopyImage(cl_command_queue command_queue, cl_mem src_image, cl_mem dst_image, const size_t * src_origin, const size_t * dst_origin, const size_t * region, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_mem, const size_t *, const size_t *, const size_t *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueCopyImage");
    return f(command_queue, src_image, dst_image, src_origin, dst_origin, region, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueCopyImageToBuffer(cl_command_queue command_queue, cl_mem src_image, cl_mem dst_buffer, const size_t * src_origin, const size_t * region, size_t dst_offset, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_mem, const size_t *, const size_t *, size_t, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueCopyImageToBuffer");
    return f(command_queue, src_image, dst_buffer, src_origin, region, dst_offset, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueFillBuffer(cl_command_queue command_queue, cl_mem buffer, const void * pattern, size_t pattern_size, size_t offset, size_t size, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, const void *, size_t, size_t, size_t, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueFillBuffer");
    return f(command_queue, buffer, pattern, pattern_size, offset, size, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueFillImage(cl_command_queue command_queue, cl_mem image, const void * fill_color, const size_t * origin, const size_t * region, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, const void *, const size_t *, const size_t *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueFillImage");
    return f(command_queue, image, fill_color, origin, region, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) void * clEnqueueMapBuffer(cl_command_queue command_queue, cl_mem buffer, cl_bool blocking_map, cl_map_flags map_flags, size_t offset, size_t size, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event, cl_int * errcode_ret) {
    typedef void * (*fn_t)(cl_command_queue, cl_mem, cl_bool, cl_map_flags, size_t, size_t, cl_uint, const cl_event *, cl_event *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueMapBuffer");
    return f(command_queue, buffer, blocking_map, map_flags, offset, size, num_events_in_wait_list, event_wait_list, event, errcode_ret);
}
__attribute__((visibility("default"))) void * clEnqueueMapImage(cl_command_queue command_queue, cl_mem image, cl_bool blocking_map, cl_map_flags map_flags, const size_t * origin, const size_t * region, size_t * image_row_pitch, size_t * image_slice_pitch, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event, cl_int * errcode_ret) {
    typedef void * (*fn_t)(cl_command_queue, cl_mem, cl_bool, cl_map_flags, const size_t *, const size_t *, size_t *, size_t *, cl_uint, const cl_event *, cl_event *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueMapImage");
    return f(command_queue, image, blocking_map, map_flags, origin, region, image_row_pitch, image_slice_pitch, num_events_in_wait_list, event_wait_list, event, errcode_ret);
}
__attribute__((visibility("default"))) cl_int clEnqueueMarker(cl_command_queue command_queue, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueMarker");
    return f(command_queue, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueMarkerWithWaitList(cl_command_queue command_queue, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueMarkerWithWaitList");
    return f(command_queue, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueMigrateMemObjects(cl_command_queue command_queue, cl_uint num_mem_objects, const cl_mem * mem_objects, cl_mem_migration_flags flags, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const cl_mem *, cl_mem_migration_flags, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueMigrateMemObjects");
    return f(command_queue, num_mem_objects, mem_objects, flags, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueNDRangeKernel(cl_command_queue command_queue, cl_kernel kernel, cl_uint work_dim, const size_t * global_work_offset, const size_t * global_work_size, const size_t * local_work_size, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_kernel, cl_uint, const size_t *, const size_t *, const size_t *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueNDRangeKernel");
    return f(command_queue, kernel, work_dim, global_work_offset, global_work_size, local_work_size, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueNativeKernel(cl_command_queue command_queue, void (CL_CALLBACK *user_func)(void *), void * args, size_t cb_args, cl_uint num_mem_objects, const cl_mem * mem_list, const void ** args_mem_loc, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, void (CL_CALLBACK *)(void *), void *, size_t, cl_uint, const cl_mem *, const void **, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueNativeKernel");
    return f(command_queue, user_func, args, cb_args, num_mem_objects, mem_list, args_mem_loc, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueReadBuffer(cl_command_queue command_queue, cl_mem buffer, cl_bool blocking_read, size_t offset, size_t size, void * ptr, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_bool, size_t, size_t, void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueReadBuffer");
    return f(command_queue, buffer, blocking_read, offset, size, ptr, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueReadBufferRect(cl_command_queue command_queue, cl_mem buffer, cl_bool blocking_read, const size_t * buffer_origin, const size_t * host_origin, const size_t * region, size_t buffer_row_pitch, size_t buffer_slice_pitch, size_t host_row_pitch, size_t host_slice_pitch, void * ptr, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_bool, const size_t *, const size_t *, const size_t *, size_t, size_t, size_t, size_t, void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueReadBufferRect");
    return f(command_queue, buffer, blocking_read, buffer_origin, host_origin, region, buffer_row_pitch, buffer_slice_pitch, host_row_pitch, host_slice_pitch, ptr, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueReadImage(cl_command_queue command_queue, cl_mem image, cl_bool blocking_read, const size_t * origin, const size_t * region, size_t row_pitch, size_t slice_pitch, void * ptr, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_bool, const size_t *, const size_t *, size_t, size_t, void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueReadImage");
    return f(command_queue, image, blocking_read, origin, region, row_pitch, slice_pitch, ptr, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueReleaseEGLObjectsKHR(cl_command_queue command_queue, cl_uint num_objects, const cl_mem* mem_objects, cl_uint num_events_in_wait_list, const cl_event* event_wait_list, cl_event* event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const cl_mem*, cl_uint, const cl_event*, cl_event*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueReleaseEGLObjectsKHR");
    return f(command_queue, num_objects, mem_objects, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueReleaseGLObjects(cl_command_queue command_queue, cl_uint num_objects, const cl_mem* mem_objects, cl_uint num_events_in_wait_list, const cl_event* event_wait_list, cl_event* event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const cl_mem*, cl_uint, const cl_event*, cl_event*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueReleaseGLObjects");
    return f(command_queue, num_objects, mem_objects, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueSVMFree(cl_command_queue command_queue, cl_uint num_svm_pointers, void * *svm_pointers, void (CL_CALLBACK *pfn_free_func)(cl_command_queue queue, cl_uint num_svm_pointers, void * svm_pointers[], void * user_data), void * user_data, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, void * *, void (CL_CALLBACK *)(cl_command_queue queue, cl_uint num_svm_pointers, void * svm_pointers[], void * user_data), void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueSVMFree");
    return f(command_queue, num_svm_pointers, svm_pointers, pfn_free_func, user_data, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueSVMMap(cl_command_queue command_queue, cl_bool blocking_map, cl_map_flags flags, void * svm_ptr, size_t size, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_bool, cl_map_flags, void *, size_t, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueSVMMap");
    return f(command_queue, blocking_map, flags, svm_ptr, size, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueSVMMemFill(cl_command_queue command_queue, void * svm_ptr, const void * pattern, size_t pattern_size, size_t size, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, void *, const void *, size_t, size_t, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueSVMMemFill");
    return f(command_queue, svm_ptr, pattern, pattern_size, size, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueSVMMemcpy(cl_command_queue command_queue, cl_bool blocking_copy, void * dst_ptr, const void * src_ptr, size_t size, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_bool, void *, const void *, size_t, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueSVMMemcpy");
    return f(command_queue, blocking_copy, dst_ptr, src_ptr, size, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueSVMMigrateMem(cl_command_queue command_queue, cl_uint num_svm_pointers, const void ** svm_pointers, const size_t * sizes, cl_mem_migration_flags flags, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const void **, const size_t *, cl_mem_migration_flags, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueSVMMigrateMem");
    return f(command_queue, num_svm_pointers, svm_pointers, sizes, flags, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueSVMUnmap(cl_command_queue command_queue, void * svm_ptr, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueSVMUnmap");
    return f(command_queue, svm_ptr, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueTask(cl_command_queue command_queue, cl_kernel kernel, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_kernel, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueTask");
    return f(command_queue, kernel, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueUnmapMemObject(cl_command_queue command_queue, cl_mem memobj, void * mapped_ptr, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueUnmapMemObject");
    return f(command_queue, memobj, mapped_ptr, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueWaitForEvents(cl_command_queue command_queue, cl_uint num_events, const cl_event * event_list) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_uint, const cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueWaitForEvents");
    return f(command_queue, num_events, event_list);
}
__attribute__((visibility("default"))) cl_int clEnqueueWriteBuffer(cl_command_queue command_queue, cl_mem buffer, cl_bool blocking_write, size_t offset, size_t size, const void * ptr, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_bool, size_t, size_t, const void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueWriteBuffer");
    return f(command_queue, buffer, blocking_write, offset, size, ptr, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueWriteBufferRect(cl_command_queue command_queue, cl_mem buffer, cl_bool blocking_write, const size_t * buffer_origin, const size_t * host_origin, const size_t * region, size_t buffer_row_pitch, size_t buffer_slice_pitch, size_t host_row_pitch, size_t host_slice_pitch, const void * ptr, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_bool, const size_t *, const size_t *, const size_t *, size_t, size_t, size_t, size_t, const void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueWriteBufferRect");
    return f(command_queue, buffer, blocking_write, buffer_origin, host_origin, region, buffer_row_pitch, buffer_slice_pitch, host_row_pitch, host_slice_pitch, ptr, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clEnqueueWriteImage(cl_command_queue command_queue, cl_mem image, cl_bool blocking_write, const size_t * origin, const size_t * region, size_t input_row_pitch, size_t input_slice_pitch, const void * ptr, cl_uint num_events_in_wait_list, const cl_event * event_wait_list, cl_event * event) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_mem, cl_bool, const size_t *, const size_t *, size_t, size_t, const void *, cl_uint, const cl_event *, cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clEnqueueWriteImage");
    return f(command_queue, image, blocking_write, origin, region, input_row_pitch, input_slice_pitch, ptr, num_events_in_wait_list, event_wait_list, event);
}
__attribute__((visibility("default"))) cl_int clFinish(cl_command_queue command_queue) {
    typedef cl_int (*fn_t)(cl_command_queue);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clFinish");
    return f(command_queue);
}
__attribute__((visibility("default"))) cl_int clFlush(cl_command_queue command_queue) {
    typedef cl_int (*fn_t)(cl_command_queue);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clFlush");
    return f(command_queue);
}
__attribute__((visibility("default"))) cl_int clGetCommandQueueInfo(cl_command_queue command_queue, cl_command_queue_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_command_queue_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetCommandQueueInfo");
    return f(command_queue, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetContextInfo(cl_context context, cl_context_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_context, cl_context_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetContextInfo");
    return f(context, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetDeviceAndHostTimer(cl_device_id device, cl_ulong* device_timestamp, cl_ulong* host_timestamp) {
    typedef cl_int (*fn_t)(cl_device_id, cl_ulong*, cl_ulong*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetDeviceAndHostTimer");
    return f(device, device_timestamp, host_timestamp);
}
__attribute__((visibility("default"))) cl_int clGetDeviceIDs(cl_platform_id platform, cl_device_type device_type, cl_uint num_entries, cl_device_id * devices, cl_uint * num_devices) {
    typedef cl_int (*fn_t)(cl_platform_id, cl_device_type, cl_uint, cl_device_id *, cl_uint *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetDeviceIDs");
    return f(platform, device_type, num_entries, devices, num_devices);
}
__attribute__((visibility("default"))) cl_int clGetDeviceInfo(cl_device_id device, cl_device_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_device_id, cl_device_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetDeviceInfo");
    return f(device, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetEventInfo(cl_event event, cl_event_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_event, cl_event_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetEventInfo");
    return f(event, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetEventProfilingInfo(cl_event event, cl_profiling_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_event, cl_profiling_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetEventProfilingInfo");
    return f(event, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) void * clGetExtensionFunctionAddressForPlatform(cl_platform_id platform, const char * func_name) {
    typedef void * (*fn_t)(cl_platform_id, const char *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetExtensionFunctionAddressForPlatform");
    return f(platform, func_name);
}
__attribute__((visibility("default"))) cl_int clGetGLContextInfoKHR(const cl_context_properties* properties, cl_gl_context_info param_name, size_t param_value_size, void* param_value, size_t* param_value_size_ret) {
    typedef cl_int (*fn_t)(const cl_context_properties*, cl_gl_context_info, size_t, void*, size_t*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetGLContextInfoKHR");
    return f(properties, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetGLObjectInfo(cl_mem memobj, cl_gl_object_type* gl_object_type, cl_GLuint* gl_object_name) {
    typedef cl_int (*fn_t)(cl_mem, cl_gl_object_type*, cl_GLuint*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetGLObjectInfo");
    return f(memobj, gl_object_type, gl_object_name);
}
__attribute__((visibility("default"))) cl_int clGetGLTextureInfo(cl_mem memobj, cl_gl_texture_info param_name, size_t param_value_size, void* param_value, size_t* param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_mem, cl_gl_texture_info, size_t, void*, size_t*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetGLTextureInfo");
    return f(memobj, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetHostTimer(cl_device_id device, cl_ulong * host_timestamp) {
    typedef cl_int (*fn_t)(cl_device_id, cl_ulong *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetHostTimer");
    return f(device, host_timestamp);
}
__attribute__((visibility("default"))) cl_int clGetImageInfo(cl_mem image, cl_image_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_mem, cl_image_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetImageInfo");
    return f(image, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetKernelArgInfo(cl_kernel kernel, cl_uint arg_indx, cl_kernel_arg_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_kernel, cl_uint, cl_kernel_arg_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetKernelArgInfo");
    return f(kernel, arg_indx, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetKernelInfo(cl_kernel kernel, cl_kernel_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_kernel, cl_kernel_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetKernelInfo");
    return f(kernel, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetKernelSubGroupInfo(cl_kernel kernel, cl_device_id device, cl_kernel_sub_group_info param_name, size_t input_value_size, const void* input_value, size_t param_value_size, void* param_value, size_t* param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_kernel, cl_device_id, cl_kernel_sub_group_info, size_t, const void*, size_t, void*, size_t*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetKernelSubGroupInfo");
    return f(kernel, device, param_name, input_value_size, input_value, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetKernelSuggestedLocalWorkSize(cl_command_queue command_queue, cl_kernel kernel, cl_uint work_dim, const size_t * global_work_offset, const size_t * global_work_size, size_t * suggested_local_work_size) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_kernel, cl_uint, const size_t *, const size_t *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetKernelSuggestedLocalWorkSize");
    return f(command_queue, kernel, work_dim, global_work_offset, global_work_size, suggested_local_work_size);
}
__attribute__((visibility("default"))) cl_int clGetKernelWorkGroupInfo(cl_kernel kernel, cl_device_id device, cl_kernel_work_group_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_kernel, cl_device_id, cl_kernel_work_group_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetKernelWorkGroupInfo");
    return f(kernel, device, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetMemObjectInfo(cl_mem memobj, cl_mem_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_mem, cl_mem_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetMemObjectInfo");
    return f(memobj, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetPipeInfo(cl_mem pipe, cl_pipe_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_mem, cl_pipe_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetPipeInfo");
    return f(pipe, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetPlatformIDs(cl_uint num_entries, cl_platform_id * platforms, cl_uint * num_platforms) {
    typedef cl_int (*fn_t)(cl_uint, cl_platform_id *, cl_uint *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetPlatformIDs");
    return f(num_entries, platforms, num_platforms);
}
__attribute__((visibility("default"))) cl_int clGetPlatformInfo(cl_platform_id platform, cl_platform_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_platform_id, cl_platform_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetPlatformInfo");
    return f(platform, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetProgramBuildInfo(cl_program program, cl_device_id device, cl_program_build_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_program, cl_device_id, cl_program_build_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetProgramBuildInfo");
    return f(program, device, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetProgramInfo(cl_program program, cl_program_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_program, cl_program_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetProgramInfo");
    return f(program, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetSamplerInfo(cl_sampler sampler, cl_sampler_info param_name, size_t param_value_size, void * param_value, size_t * param_value_size_ret) {
    typedef cl_int (*fn_t)(cl_sampler, cl_sampler_info, size_t, void *, size_t *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetSamplerInfo");
    return f(sampler, param_name, param_value_size, param_value, param_value_size_ret);
}
__attribute__((visibility("default"))) cl_int clGetSupportedImageFormats(cl_context context, cl_mem_flags flags, cl_mem_object_type image_type, cl_uint num_entries, cl_image_format * image_formats, cl_uint * num_image_formats) {
    typedef cl_int (*fn_t)(cl_context, cl_mem_flags, cl_mem_object_type, cl_uint, cl_image_format *, cl_uint *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clGetSupportedImageFormats");
    return f(context, flags, image_type, num_entries, image_formats, num_image_formats);
}
__attribute__((visibility("default"))) cl_program clLinkProgram(cl_context context, cl_uint num_devices, const cl_device_id * device_list, const char * options, cl_uint num_input_programs, const cl_program * input_programs, void (CL_CALLBACK *pfn_notify)(cl_program program, void * user_data), void * user_data, cl_int * errcode_ret) {
    typedef cl_program (*fn_t)(cl_context, cl_uint, const cl_device_id *, const char *, cl_uint, const cl_program *, void (CL_CALLBACK *)(cl_program program, void * user_data), void *, cl_int *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clLinkProgram");
    return f(context, num_devices, device_list, options, num_input_programs, input_programs, pfn_notify, user_data, errcode_ret);
}
__attribute__((visibility("default"))) cl_int clReleaseCommandQueue(cl_command_queue command_queue) {
    typedef cl_int (*fn_t)(cl_command_queue);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clReleaseCommandQueue");
    return f(command_queue);
}
__attribute__((visibility("default"))) cl_int clReleaseContext(cl_context context) {
    typedef cl_int (*fn_t)(cl_context);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clReleaseContext");
    return f(context);
}
__attribute__((visibility("default"))) cl_int clReleaseDevice(cl_device_id device) {
    typedef cl_int (*fn_t)(cl_device_id);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clReleaseDevice");
    return f(device);
}
__attribute__((visibility("default"))) cl_int clReleaseEvent(cl_event event) {
    typedef cl_int (*fn_t)(cl_event);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clReleaseEvent");
    return f(event);
}
__attribute__((visibility("default"))) cl_int clReleaseKernel(cl_kernel kernel) {
    typedef cl_int (*fn_t)(cl_kernel);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clReleaseKernel");
    return f(kernel);
}
__attribute__((visibility("default"))) cl_int clReleaseMemObject(cl_mem memobj) {
    typedef cl_int (*fn_t)(cl_mem);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clReleaseMemObject");
    return f(memobj);
}
__attribute__((visibility("default"))) cl_int clReleaseProgram(cl_program program) {
    typedef cl_int (*fn_t)(cl_program);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clReleaseProgram");
    return f(program);
}
__attribute__((visibility("default"))) cl_int clReleaseSampler(cl_sampler sampler) {
    typedef cl_int (*fn_t)(cl_sampler);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clReleaseSampler");
    return f(sampler);
}
__attribute__((visibility("default"))) cl_int clRetainCommandQueue(cl_command_queue command_queue) {
    typedef cl_int (*fn_t)(cl_command_queue);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clRetainCommandQueue");
    return f(command_queue);
}
__attribute__((visibility("default"))) cl_int clRetainContext(cl_context context) {
    typedef cl_int (*fn_t)(cl_context);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clRetainContext");
    return f(context);
}
__attribute__((visibility("default"))) cl_int clRetainDevice(cl_device_id device) {
    typedef cl_int (*fn_t)(cl_device_id);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clRetainDevice");
    return f(device);
}
__attribute__((visibility("default"))) cl_int clRetainEvent(cl_event event) {
    typedef cl_int (*fn_t)(cl_event);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clRetainEvent");
    return f(event);
}
__attribute__((visibility("default"))) cl_int clRetainKernel(cl_kernel kernel) {
    typedef cl_int (*fn_t)(cl_kernel);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clRetainKernel");
    return f(kernel);
}
__attribute__((visibility("default"))) cl_int clRetainMemObject(cl_mem memobj) {
    typedef cl_int (*fn_t)(cl_mem);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clRetainMemObject");
    return f(memobj);
}
__attribute__((visibility("default"))) cl_int clRetainProgram(cl_program program) {
    typedef cl_int (*fn_t)(cl_program);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clRetainProgram");
    return f(program);
}
__attribute__((visibility("default"))) cl_int clRetainSampler(cl_sampler sampler) {
    typedef cl_int (*fn_t)(cl_sampler);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clRetainSampler");
    return f(sampler);
}
__attribute__((visibility("default"))) void * clSVMAlloc(cl_context context, cl_svm_mem_flags flags, size_t size, cl_uint alignment) {
    typedef void * (*fn_t)(cl_context, cl_svm_mem_flags, size_t, cl_uint);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSVMAlloc");
    return f(context, flags, size, alignment);
}
__attribute__((visibility("default"))) void clSVMFree(cl_context context, void * svm_pointer) {
    typedef void (*fn_t)(cl_context, void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSVMFree");
    return f(context, svm_pointer);
}
__attribute__((visibility("default"))) cl_int clSetCommandQueueProperty(cl_command_queue command_queue, cl_command_queue_properties properties, cl_bool enable, cl_command_queue_properties * old_properties) {
    typedef cl_int (*fn_t)(cl_command_queue, cl_command_queue_properties, cl_bool, cl_command_queue_properties *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetCommandQueueProperty");
    return f(command_queue, properties, enable, old_properties);
}
__attribute__((visibility("default"))) cl_int clSetContextDestructorCallback(cl_context context, void (CL_CALLBACK *pfn_notify)(cl_context context, void* user_data), void* user_data) {
    typedef cl_int (*fn_t)(cl_context, void (CL_CALLBACK *)(cl_context context, void* user_data), void*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetContextDestructorCallback");
    return f(context, pfn_notify, user_data);
}
__attribute__((visibility("default"))) cl_int clSetDefaultDeviceCommandQueue(cl_context context, cl_device_id device, cl_command_queue command_queue) {
    typedef cl_int (*fn_t)(cl_context, cl_device_id, cl_command_queue);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetDefaultDeviceCommandQueue");
    return f(context, device, command_queue);
}
__attribute__((visibility("default"))) cl_int clSetEventCallback(cl_event event, cl_int command_exec_callback_type, void (CL_CALLBACK *pfn_notify)(cl_event event, cl_int event_command_status, void * user_data), void * user_data) {
    typedef cl_int (*fn_t)(cl_event, cl_int, void (CL_CALLBACK *)(cl_event event, cl_int event_command_status, void * user_data), void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetEventCallback");
    return f(event, command_exec_callback_type, pfn_notify, user_data);
}
__attribute__((visibility("default"))) cl_int clSetKernelArg(cl_kernel kernel, cl_uint arg_index, size_t arg_size, const void * arg_value) {
    typedef cl_int (*fn_t)(cl_kernel, cl_uint, size_t, const void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetKernelArg");
    return f(kernel, arg_index, arg_size, arg_value);
}
__attribute__((visibility("default"))) cl_int clSetKernelArgSVMPointer(cl_kernel kernel, cl_uint arg_index, const void * arg_value) {
    typedef cl_int (*fn_t)(cl_kernel, cl_uint, const void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetKernelArgSVMPointer");
    return f(kernel, arg_index, arg_value);
}
__attribute__((visibility("default"))) cl_int clSetKernelExecInfo(cl_kernel kernel, cl_kernel_exec_info param_name, size_t param_value_size, const void * param_value) {
    typedef cl_int (*fn_t)(cl_kernel, cl_kernel_exec_info, size_t, const void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetKernelExecInfo");
    return f(kernel, param_name, param_value_size, param_value);
}
__attribute__((visibility("default"))) cl_int clSetMemObjectDestructorCallback(cl_mem memobj, void (CL_CALLBACK *pfn_notify)(cl_mem memobj, void * user_data), void * user_data) {
    typedef cl_int (*fn_t)(cl_mem, void (CL_CALLBACK *)(cl_mem memobj, void * user_data), void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetMemObjectDestructorCallback");
    return f(memobj, pfn_notify, user_data);
}
__attribute__((visibility("default"))) cl_int clSetProgramReleaseCallback(cl_program program, void (CL_CALLBACK *pfn_notify)(cl_program program, void * user_data), void * user_data) {
    typedef cl_int (*fn_t)(cl_program, void (CL_CALLBACK *)(cl_program program, void * user_data), void *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetProgramReleaseCallback");
    return f(program, pfn_notify, user_data);
}
__attribute__((visibility("default"))) cl_int clSetProgramSpecializationConstant(cl_program program, cl_uint spec_id, size_t spec_size, const void* spec_value) {
    typedef cl_int (*fn_t)(cl_program, cl_uint, size_t, const void*);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetProgramSpecializationConstant");
    return f(program, spec_id, spec_size, spec_value);
}
__attribute__((visibility("default"))) cl_int clSetUserEventStatus(cl_event event, cl_int execution_status) {
    typedef cl_int (*fn_t)(cl_event, cl_int);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clSetUserEventStatus");
    return f(event, execution_status);
}
__attribute__((visibility("default"))) cl_int clUnloadCompiler() {
    typedef cl_int (*fn_t)();
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clUnloadCompiler");
    return f();
}
__attribute__((visibility("default"))) cl_int clUnloadPlatformCompiler(cl_platform_id platform) {
    typedef cl_int (*fn_t)(cl_platform_id);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clUnloadPlatformCompiler");
    return f(platform);
}
__attribute__((visibility("default"))) cl_int clWaitForEvents(cl_uint num_events, const cl_event * event_list) {
    typedef cl_int (*fn_t)(cl_uint, const cl_event *);
    static fn_t f;
    if (!f) f = (fn_t)dlsym(opencl_sphal_handle(), "clWaitForEvents");
    return f(num_events, event_list);
}
