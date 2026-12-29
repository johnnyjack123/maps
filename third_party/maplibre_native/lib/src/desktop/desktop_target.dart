import 'dart:io';

import 'package:maplibre_native/src/desktop/desktop_plugin.dart';
import 'package:maplibre_native/src/frame_target.dart';
import 'package:maplibre_native/src/logging.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart'
    show MapLogCategory;

/// The device on Flutter's GPU that every map renders with, which lives as
/// long as the process, or why there is none.
final (GpuDeviceHandle?, String?) _gpuDevice = _createGpuDevice();

/// The device on Flutter's GPU that every map renders with, or null
/// where Flutter's GPU has none, so the C library picks a device.
GpuDeviceHandle? get desktopGpuDevice => _gpuDevice.$1;

/// The DXGI vendor IDs of Qualcomm: `QCOM` in ASCII, and its PCI ID.
const _qualcommVendors = {0x4D4F4351, 0x5143};

(GpuDeviceHandle?, String?) _createGpuDevice() {
  final (id, unavailable) = DesktopPlugin.gpuId();
  if (id == null) return (null, unavailable);
  if (!Platform.isWindows) {
    return _tryGpuDevice(
      GpuDeviceOptions(backend: RenderBackend.vulkan, adapterUuid: id),
    );
  }
  // LOCAL PATCH: Qualcomm's Vulkan driver for the Adreno X1 can't be used to
  // share textures. Until version 31.0.187.1 it offered no export, which left
  // only the CPU readback and about 25 frames per second. Since then it offers
  // one, but every shared texture stays empty and the map blank. D3D12 works
  // with both.
  if (_qualcommVendors.contains(DesktopPlugin.gpuVendor())) {
    return _tryGpuDevice(
      GpuDeviceOptions(backend: RenderBackend.d3d12, adapterLuid: id),
    );
  }
  final vulkan = _tryGpuDevice(
    GpuDeviceOptions(backend: RenderBackend.vulkan, adapterLuid: id),
  );
  if (_sharesTextures(vulkan.$1)) return vulkan;
  // LOCAL PATCH: D3D12 is still faster than the CPU readback.
  final d3d12 = _tryGpuDevice(
    GpuDeviceOptions(backend: RenderBackend.d3d12, adapterLuid: id),
  );
  if (_sharesTextures(d3d12.$1)) {
    vulkan.$1?.dispose();
    return d3d12;
  }
  d3d12.$1?.dispose();
  return vulkan;
}

(GpuDeviceHandle?, String?) _tryGpuDevice(GpuDeviceOptions options) {
  try {
    return (GpuDeviceHandle.create(options: options), null);
  } on MaplibreException catch (error) {
    return (null, "no ${options.backend} device on Flutter's GPU: $error");
  }
}

bool _sharesTextures(GpuDeviceHandle? device) =>
    device?.getCapabilities().exportKinds.contains(
      GpuExportKindFlag.dxgiSharedHandle,
    ) ??
    false;

/// Creates the target of a Windows or Linux map, which renders through Vulkan
/// on the map's core worker, on the GPU that Flutter renders on.
///
/// The map renders into a ring of images that the C library allocates
/// and Flutter's graphics API shares, without a CPU copy: DXGI shared
/// textures on Windows, and images whose memory OpenGL imports on Linux.
/// Where the GPU can't share them, each frame is read back as RGBA8 into a
/// pixel buffer texture.
FrameTarget createDesktopTarget() {
  final (target, unavailable) = _zeroCopyTarget();
  if (target != null) return target;
  logWarning(
    MapLogCategory.graphicsBackend,
    'zero-copy textures are unavailable ($unavailable), falling back to CPU '
    'readback.',
  );
  return _PixelBufferTarget(DesktopPlugin.createPixelTexture());
}

(FrameTarget?, String?) _zeroCopyTarget() {
  final (device, unavailable) = _gpuDevice;
  if (device == null) return (null, unavailable);
  final kind = Platform.isWindows
      ? GpuExportKindFlag.dxgiSharedHandle
      : GpuExportKindFlag.opaqueFd;
  if (!device.getCapabilities().exportKinds.contains(kind)) {
    return (null, "Flutter's GPU can't export the ring to Flutter");
  }
  final (id, error) = Platform.isWindows
      ? DesktopPlugin.createSharedTexture()
      : DesktopPlugin.createGpuTexture();
  if (id == null) return (null, error);
  return (
    Platform.isWindows
        ? _DxgiRingTarget(id, device)
        : _GlRingTarget(id, device),
    null,
  );
}

/// A ring of images on [device] that the plugin texture [textureId] shows.
abstract base class _DesktopRingTarget extends RingTarget {
  _DesktopRingTarget(super.textureId, GpuDeviceHandle super.device);

  @override
  void disposeTexture() => DesktopPlugin.disposeTexture(textureId);
}

/// A ring of DXGI shared textures. Each frame is copied on the GPU into the
/// texture Flutter shows before it is released.
final class _DxgiRingTarget extends _DesktopRingTarget {
  _DxgiRingTarget(super.textureId, super.device);

  @override
  bool get holdsFrames => false;

  @override
  GpuExportKindFlag get exportKind => GpuExportKindFlag.dxgiSharedHandle;

  @override
  AcquiredFrameTextureKind get textureKind =>
      AcquiredFrameTextureKind.dxgiSharedTexture;

  @override
  void presentFrame(
    ScopedAcquiredFrameTexture texture,
    AcquiredFrameInfo info,
  ) {
    final value = switch (texture) {
      ScopedAcquiredFrameTextureDxgiSharedTexture(:final value) => value,
      _ => throw StateError(
        'The target asked for a DXGI shared texture, got $texture',
      ),
    };
    DesktopPlugin.presentSharedTexture(
      textureId,
      ring: ring,
      slot: info.slot,
      handle: value.handle.address,
    );
  }
}

/// A ring of Vulkan images whose memory Flutter's OpenGL context imports and
/// samples, so frames are held until their slots are free.
final class _GlRingTarget extends _DesktopRingTarget {
  _GlRingTarget(super.textureId, super.device);

  @override
  bool get holdsFrames => true;

  @override
  GpuExportKindFlag get exportKind => GpuExportKindFlag.opaqueFd;

  @override
  AcquiredFrameTextureKind get textureKind => AcquiredFrameTextureKind.opaqueFd;

  @override
  void presentFrame(
    ScopedAcquiredFrameTexture texture,
    AcquiredFrameInfo info,
  ) {
    final value = switch (texture) {
      ScopedAcquiredFrameTextureOpaqueFd(:final value) => value,
      _ => throw StateError('The target asked for an opaque fd, got $texture'),
    };
    DesktopPlugin.presentGpuTexture(
      textureId,
      ring: ring,
      slot: info.slot,
      fd: value.fd,
      size: value.allocationSize,
      dedicated: value.dedicated,
      width: info.width,
      height: info.height,
    );
  }

  @override
  bool slotInUse(int slot) => DesktopPlugin.slotInUse(textureId, slot);
}

/// An offscreen target whose frames are read back to the CPU into a pixel
/// buffer texture, where the GPU can't share memory with Flutter.
final class _PixelBufferTarget extends FrameTarget {
  _PixelBufferTarget(this.textureId);

  @override
  final int textureId;

  final _frames = FrameReader();

  @override
  bool get isZeroCopy => false;

  @override
  Future<void> attach(MapHandle map, LogicalExtent extent, Wake frameWake) =>
      map.attachTarget(
        RenderTarget.offscreen(
          OffscreenTarget(logicalSize: logicalSize(extent)),
        ),
        attachOptions(frameWake),
        device: desktopGpuDevice,
      );

  @override
  Future<void> resize(MapHandle map, LogicalExtent extent) =>
      map.resize(extent);

  @override
  Future<bool> present(MapHandle map) async {
    final image = await _frames.read(map);
    if (image == null) return false;
    DesktopPlugin.updatePixelTexture(
      textureId,
      width: image.info.width,
      height: image.info.height,
      stride: image.info.stride,
      pixels: image.data,
    );
    return true;
  }

  @override
  void dispose() => DesktopPlugin.disposeTexture(textureId);
}
