import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../constans/app_constants.dart';
import '../../../services/api_client.dart';
import '../../../utilis/app_colors.dart';
import '../../../utilis/app_text_style.dart';

// Warna hijau utama, dipakai bersama
const _green = Color(0xFF219653);

/// Halaman detail materi: preview PDF/gambar, navigasi halaman, dan tombol selesai.
class DetailMateriPage extends StatefulWidget {
  final String judul;
  final String mapel;
  final String kelas;
  final String? deskripsi;
  final String? fileUrl;
  final int totalHalaman;
  final int halamanAwal;

  const DetailMateriPage({
    super.key,
    this.judul = 'Materi Pembelajaran',
    this.mapel = '',
    this.kelas = '',
    this.deskripsi,
    this.fileUrl,
    this.totalHalaman = 1,
    this.halamanAwal = 1,
  });

  @override
  State<DetailMateriPage> createState() => _DetailMateriPageState();
}

class _DetailMateriPageState extends State<DetailMateriPage> {
  late int _halaman = widget.halamanAwal.clamp(1, widget.totalHalaman);

  // Controller halaman & zoom
  late final PageController _pageController = PageController(
    initialPage: (_halaman - 1).clamp(0, 9999),
  );
  final TransformationController _zoomController = TransformationController();
  bool _isZoomed = false;

  // State preview file
  bool _loadingFile = false;
  bool _isPdf = false;
  Uint8List? _imageBytes;
  String? _previewError;
  final List<PdfRaster> _pdfPages = [];
  StreamSubscription<PdfRaster>? _rasterSub;
  bool _rasterDone = false;

  // Total halaman: dari hasil render PDF jika ada, jika tidak dari widget
  int get _effectiveTotalHalaman =>
      _pdfPages.isNotEmpty ? _pdfPages.length : widget.totalHalaman;

  @override
  void initState() {
    super.initState();
    _zoomController.addListener(_onZoomChanged);
    _muatPreviewFile();
  }

  @override
  void dispose() {
    _rasterSub?.cancel();
    _zoomController.removeListener(_onZoomChanged);
    _zoomController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // Update status zoom saat skala berubah
  void _onZoomChanged() {
    final scale = _zoomController.value.getMaxScaleOnAxis();
    final zoomed = scale > 1.02;
    if (zoomed != _isZoomed && mounted) {
      setState(() => _isZoomed = zoomed);
    }
  }

  void _resetZoom() {
    if (_isZoomed) {
      _zoomController.value = Matrix4.identity();
    }
  }

  // Ubah URL/path dari backend menjadi Uri yang valid
  Uri? _resolveFileUri(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final parsed = Uri.tryParse(trimmed);
    if (parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https')) {
      return parsed;
    }

    // Jika path relatif dari backend (misal /uploads/xxx.pdf), gabungkan dengan origin baseUrl
    if (trimmed.contains('/')) {
      final base = Uri.parse(AppConstants.baseUrl);
      final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
      return Uri.parse('${base.origin}$normalizedPath');
    }

    return null;
  }

  // Cek apakah byte file adalah PDF (diawali "%PDF")
  bool _looksLikePdfBytes(Uint8List bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46; // %PDF
  }

  // Unduh file lalu tampilkan sebagai PDF atau gambar
  Future<void> _muatPreviewFile() async {
    final rawUrl = widget.fileUrl?.trim() ?? '';
    if (rawUrl.isEmpty) return;

    final uri = _resolveFileUri(rawUrl);
    if (uri == null) return;

    setState(() {
      _loadingFile = true;
      _previewError = null;
    });

    try {
      var response = await http.get(uri).timeout(AppConstants.connectTimeout);

      // Jika butuh token auth pada host backend yang sama, coba ulang dengan Bearer token
      final baseHost = Uri.parse(AppConstants.baseUrl).host;
      final token = ApiClient.instance.accessToken;
      if ((response.statusCode == 401 || response.statusCode == 403) &&
          uri.host == baseHost &&
          token != null &&
          token.isNotEmpty) {
        response = await http
            .get(uri, headers: {'Authorization': 'Bearer $token'})
            .timeout(AppConstants.connectTimeout);
      }

      if (!mounted) return;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        setState(() {
          _loadingFile = false;
          _previewError =
              'Preview tidak dapat dimuat (${response.statusCode}).';
        });
        return;
      }

      final bytes = response.bodyBytes;
      final contentType = (response.headers['content-type'] ?? '')
          .toLowerCase();
      final pathLower = uri.path.toLowerCase();

      // File PDF
      if (_looksLikePdfBytes(bytes) ||
          contentType.contains('application/pdf') ||
          pathLower.endsWith('.pdf')) {
        _mulaiRasterPdf(bytes);
        return;
      }

      // File gambar
      if (contentType.startsWith('image/') ||
          pathLower.endsWith('.png') ||
          pathLower.endsWith('.jpg') ||
          pathLower.endsWith('.jpeg') ||
          pathLower.endsWith('.webp')) {
        setState(() {
          _imageBytes = bytes;
          _loadingFile = false;
        });
        return;
      }

      setState(() {
        _loadingFile = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingFile = false;
        _previewError =
            'Preview tidak tersedia di aplikasi. Gunakan tombol Buka / Unduh File.';
      });
    }
  }

  // Render PDF jadi gambar per halaman (bertahap lewat stream)
  void _mulaiRasterPdf(Uint8List pdfBytes) {
    _rasterSub?.cancel();
    _pdfPages.clear();
    _rasterDone = false;
    _isPdf = true;

    _rasterSub = Printing.raster(pdfBytes, dpi: 144).listen(
      (page) {
        if (!mounted) return;
        setState(() {
          _pdfPages.add(page);
          _loadingFile = false;
          if (_halaman > _pdfPages.length) {
            _halaman = _pdfPages.length;
          }
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _loadingFile = false;
          if (_pdfPages.isEmpty) {
            _isPdf = false;
            _previewError =
                'Gagal merender PDF. Gunakan tombol Buka / Unduh File.';
          }
        });
      },
      onDone: () {
        if (!mounted) return;
        setState(() {
          _loadingFile = false;
          _rasterDone = true;
          if (_pdfPages.isEmpty) {
            _isPdf = false;
            _previewError = 'File PDF kosong atau tidak dapat dibaca.';
          }
        });
      },
    );
  }

  // Pindah halaman (delta: -1 mundur, 1 maju)
  void _ganti(int delta) {
    final total = _effectiveTotalHalaman;
    final next = _halaman + delta;
    if (next < 1 || next > total) return;

    _resetZoom();
    if (_isPdf && _pdfPages.isNotEmpty && _pageController.hasClients) {
      _pageController.animateToPage(
        next - 1,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  // Buka PDF layar penuh, lalu sinkronkan halaman terakhir saat kembali
  void _bukaFullscreenPdf() {
    if (!_isPdf || _pdfPages.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullscreenPdfViewer(
          judul: widget.judul,
          pages: _pdfPages,
          initialPage: _halaman - 1,
        ),
      ),
    ).then((lastPage) {
      if (lastPage is int &&
          mounted &&
          _pageController.hasClients &&
          lastPage >= 0 &&
          lastPage < _pdfPages.length) {
        _pageController.jumpToPage(lastPage);
      }
    });
  }

  // Tandai materi selesai lalu kembali
  void _selesaikan() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Materi ditandai selesai'),
        duration: Duration(seconds: 2),
      ),
    );
    Navigator.pop(context, true);
  }

  // Buka file di aplikasi eksternal; jika gagal, salin tautan ke clipboard
  Future<void> _bukaAtauUnduhFile() async {
    final url = widget.fileUrl?.trim() ?? '';
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Materi ini tidak memiliki lampiran file.'),
        ),
      );
      return;
    }

    final uri = _resolveFileUri(url);
    if (uri != null) {
      try {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return;
      } catch (_) {}
    }

    await Clipboard.setData(ClipboardData(text: uri?.toString() ?? url));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal membuka file otomatis. Tautan disalin: $url'),
      ),
    );
  }

  // Kartu viewer PDF (geser, zoom, tombol fullscreen)
  Widget _buildPdfViewerCard(double viewerHeight) {
    return Container(
      width: double.infinity,
      height: viewerHeight,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Loading sebelum halaman pertama siap
          if (_pdfPages.isEmpty)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: _green),
                  SizedBox(height: 12),
                  Text(
                    'Memuat halaman PDF...',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            PageView.builder(
              controller: _pageController,
              // Matikan geser halaman saat sedang zoom
              physics: _isZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              itemCount: _pdfPages.length,
              onPageChanged: (index) {
                _resetZoom();
                setState(() => _halaman = index + 1);
              },
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  transformationController: _zoomController,
                  minScale: 1.0,
                  maxScale: 4.0,
                  panEnabled: _isZoomed,
                  child: Container(
                    color: const Color(0xFFF9FAFB),
                    padding: const EdgeInsets.all(8),
                    child: Center(
                      child: Image(
                        image: PdfRasterImage(_pdfPages[index]),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                );
              },
            ),
          // Label "Memuat..." dan tombol fullscreen
          if (_pdfPages.isNotEmpty)
            Positioned(
              top: 8,
              right: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_rasterDone)
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Memuat...',
                        style: TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  Material(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: _bukaFullscreenPdf,
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.fullscreen,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // Kartu info cadangan untuk file non-PDF (judul, deskripsi, gambar, URL file)
  Widget _buildFallbackInfoCard() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 240, maxHeight: 340),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.topLeft,
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.judul,
              style: AppTextStyle.headingSmall.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.mapel} • ${widget.kelas}',
              style: AppTextStyle.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const Divider(height: 24),
            if (_loadingFile)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: _green),
                      SizedBox(height: 10),
                      Text(
                        'Memeriksa lampiran materi...',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Text(
                (widget.deskripsi != null &&
                        widget.deskripsi!.trim().isNotEmpty)
                    ? widget.deskripsi!
                    : 'Silakan pelajari materi dan lampiran yang disediakan oleh guru.',
                style: AppTextStyle.bodyMedium.copyWith(height: 1.5),
              ),
              // Gambar lampiran (jika ada)
              if (_imageBytes != null) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    _imageBytes!,
                    width: double.infinity,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
              // Info URL file
              if (widget.fileUrl != null &&
                  widget.fileUrl!.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.attach_file, size: 18, color: _green),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.fileUrl!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.bodySmall.copyWith(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Pesan error preview
              if (_previewError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _previewError!,
                  style: AppTextStyle.bodySmall.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  // Baris tombol Kembali / indikator halaman / Selanjutnya
  Widget _buildPageNavigationRow() {
    final total = _effectiveTotalHalaman;
    final canBack = _halaman > 1;
    final canNext = _halaman < total;

    // Style tombol navigasi (dipakai untuk kedua tombol)
    final navStyle = ElevatedButton.styleFrom(
      backgroundColor: _green,
      foregroundColor: AppColors.white,
      disabledBackgroundColor: const Color(0xFFD1D5DB),
      disabledForegroundColor: const Color(0xFF6B7280),
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        ElevatedButton(
          onPressed: canBack ? () => _ganti(-1) : null,
          style: navStyle,
          child: const Text(
            'Kembali',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          'Halaman: $_halaman / $total',
          style: AppTextStyle.headingSmall.copyWith(fontSize: 12),
        ),
        ElevatedButton(
          onPressed: canNext ? () => _ganti(1) : null,
          style: navStyle,
          child: const Text(
            'Selanjutnya',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final viewerHeight = (screenHeight * 0.50).clamp(320.0, 520.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF157A4F), Color(0xFF22A06B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 18),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.headingSmall.copyWith(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

              const SizedBox(height: 12),

              // Tampilan PDF atau fallback
              if (_isPdf) ...[
                _buildPdfViewerCard(viewerHeight),
                const SizedBox(height: 10),
                _buildPageNavigationRow(),
                // Kartu deskripsi (jika ada)
                if (widget.deskripsi != null &&
                    widget.deskripsi!.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.mapel} • ${widget.kelas}',
                          style: AppTextStyle.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.deskripsi!,
                          style: AppTextStyle.bodyMedium.copyWith(
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ] else ...[
                _buildFallbackInfoCard(),
              ],

              const SizedBox(height: 14),

              // Tombol buka / unduh file
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: OutlinedButton(
                    onPressed: _bukaAtauUnduhFile,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: _green,
                      side: const BorderSide(color: Colors.black87),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Buka / Unduh File',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Tombol selesaikan materi
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton(
                    onPressed: _selesaikan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: AppColors.white,
                      elevation: 4,
                      shadowColor: Colors.black26,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Selesaikan Materi',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
        ],
      ),
    );
  }
}

/// Viewer PDF layar penuh; mengembalikan indeks halaman terakhir saat ditutup.
class _FullscreenPdfViewer extends StatefulWidget {
  final String judul;
  final List<PdfRaster> pages;
  final int initialPage;

  const _FullscreenPdfViewer({
    required this.judul,
    required this.pages,
    required this.initialPage,
  });

  @override
  State<_FullscreenPdfViewer> createState() => _FullscreenPdfViewerState();
}

class _FullscreenPdfViewerState extends State<_FullscreenPdfViewer> {
  late int _currentIndex = widget.initialPage.clamp(0, widget.pages.length - 1);
  late final PageController _controller = PageController(
    initialPage: _currentIndex,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Pindah ke halaman tertentu dengan animasi
  void _goTo(int index) {
    if (index < 0 || index >= widget.pages.length) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close),
          // Kirim halaman terakhir ke halaman sebelumnya
          onPressed: () => Navigator.pop(context, _currentIndex),
        ),
        title: Text(
          widget.judul,
          style: const TextStyle(fontSize: 14, color: Colors.white),
        ),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.pages.length,
        onPageChanged: (i) => setState(() => _currentIndex = i),
        itemBuilder: (context, index) {
          return InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.5,
            child: Center(
              child: Image(
                image: PdfRasterImage(widget.pages[index]),
                fit: BoxFit.contain,
              ),
            ),
          );
        },
      ),
      // Navigasi bawah
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.black87,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ElevatedButton(
                onPressed: _currentIndex > 0
                    ? () => _goTo(_currentIndex - 1)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.white24,
                  disabledForegroundColor: Colors.white54,
                ),
                child: const Text('Kembali'),
              ),
              Text(
                'Halaman: ${_currentIndex + 1} / ${widget.pages.length}',
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              ElevatedButton(
                onPressed: _currentIndex < widget.pages.length - 1
                    ? () => _goTo(_currentIndex + 1)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.white24,
                  disabledForegroundColor: Colors.white54,
                ),
                child: const Text('Selanjutnya'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
