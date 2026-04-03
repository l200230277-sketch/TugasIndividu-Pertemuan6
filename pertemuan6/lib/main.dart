import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

/// Judul halaman utama & tab browser — ubah di sini jika mau nama lain.
const String kHomeTitle = 'Daftar Buku PDF';

/// Satu entri per file PDF di `assets/pdfs/`. Urutan = urutan di daftar (10 buku).
const List<String> kPdfAssetPaths = [
  'assets/pdfs/book.pdf',
  'assets/pdfs/Buku Praktis Bahasa Indonesia 1 2003.pdf',
  'assets/pdfs/d2l-en.pdf',
  'assets/pdfs/Data Processing Games-Paramesti-L200230277.pdf',
  'assets/pdfs/How to Write Methodology.pdf',
  'assets/pdfs/Introduction_To_Computer_Science_-_WEB.pdf',
  'assets/pdfs/KAELAN PENDIDIKAN PANCASILA_text.pdf',
  'assets/pdfs/KAMUS MINI ILMU HADIS BARAT.pdf',
  'assets/pdfs/ods-python.pdf',
  'assets/pdfs/thinkpython2.pdf',
];

String _titleFromPdfPath(String assetPath) {
  final name = assetPath.split('/').last;
  return name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '').replaceAll('_', ' ');
}

List<Book> _buildBooksFromAssets() {
  return [
    for (final path in kPdfAssetPaths)
      Book(
        title: _titleFromPdfPath(path),
        author: 'PDF lokal',
        description: 'Bacaan dari file: ${path.split('/').last}',
        pdfAssetPath: path,
      ),
  ];
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: kHomeTitle,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: BookListScreen(books: _buildBooksFromAssets()),
    );
  }
}

class Book {
  final String title;
  final String author;
  final String description;
  final String pdfAssetPath;

  const Book({
    required this.title,
    required this.author,
    required this.description,
    required this.pdfAssetPath,
  });
}

class BookListScreen extends StatelessWidget {
  const BookListScreen({super.key, required this.books});

  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(kHomeTitle)),
      body: ListView.builder(
        itemCount: books.length,
        itemBuilder: (context, index) {
          return ListTile(
            title: Text(books[index].title),
            subtitle: Text(books[index].author),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => BookDetailScreen(
                    book: books[index],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class BookDetailScreen extends StatelessWidget {
  final Book book;

  const BookDetailScreen({super.key, required this.book});

  void _navigateToReadingPage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReadingBookFile(book: book),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(book.title)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Title: ${book.title}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Author: ${book.author}',
              style: const TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 12),
            const Text(
              'Description:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(book.description, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Back'),
            ),
            ElevatedButton(
              onPressed: () => _navigateToReadingPage(context),
              child: const Text('Read the book'),
            ),
          ],
        ),
      ),
    );
  }
}

class ReadingBookFile extends StatefulWidget {
  final Book book;

  const ReadingBookFile({super.key, required this.book});

  @override
  State<ReadingBookFile> createState() => _ReadingBookFileState();
}

class _ReadingBookFileState extends State<ReadingBookFile> {
  String? _localPdfPath;
  bool _isLoading = true;

  Future<void> _preparePdfFile() async {
    try {
      if (kIsWeb) {
        final String encoded = widget.book.pdfAssetPath
            .split('/')
            .map(Uri.encodeComponent)
            .join('/');
        final Uri uri = Uri.parse('/$encoded');
        final bool launched = await launchUrl(uri, webOnlyWindowName: '_blank');
        if (!mounted) return;
        setState(() {
          _isLoading = false;
        });
        if (!launched) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal membuka PDF di web.')),
          );
        }
        return;
      }

      final ByteData data = await rootBundle.load(widget.book.pdfAssetPath);
      final List<int> bytes = data.buffer.asUint8List();
      final Directory tempDir = await getTemporaryDirectory();
      final String outputPath = '${tempDir.path}/current_book.pdf';
      final File file = File(outputPath);

      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      setState(() {
        _localPdfPath = file.path;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memuat file PDF asset.')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preparePdfFile();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Reading: ${widget.book.title}')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : (kIsWeb
              ? Center(
                  child: ElevatedButton(
                    onPressed: _preparePdfFile,
                    child: const Text('Open PDF'),
                  ),
                )
              : _localPdfPath == null
              ? const Center(child: Text('PDF tidak tersedia.'))
              : PDFView(
                  filePath: _localPdfPath!,
                  enableSwipe: true,
                  swipeHorizontal: false,
                  autoSpacing: false,
                )),
    );
  }
}