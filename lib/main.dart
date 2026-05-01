import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Распознавание текста',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const TextRecognitionPage(),
    );
  }
}

class TextRecognitionPage extends StatefulWidget {
  const TextRecognitionPage({super.key});

  @override
  State<TextRecognitionPage> createState() => _TextRecognitionPageState();
}

class _TextRecognitionPageState extends State<TextRecognitionPage> {
  // Для мобильных / desktop
  File? _imageFile;

  // Для Web
  Uint8List? _webImageBytes;

  String _recognizedText = '';
  bool _isProcessing = false;

  final ImagePicker _imagePicker = ImagePicker();

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(source: source);

      if (pickedFile == null) return;
      if (!mounted) return;

      if (kIsWeb) {
        // Web: показываем картинку, но распознавание текста через ML Kit не поддерживаем
        final bytes = await pickedFile.readAsBytes();

        setState(() {
          _webImageBytes = bytes;
          _imageFile = null;
          _recognizedText = '';
          _isProcessing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'На веб-версии распознавание текста пока не поддерживается.',
            ),
          ),
        );

        return;
      }

      // Не Web: используем File и Tesseract OCR (офлайн)
      setState(() {
        _imageFile = File(pickedFile.path);
        _webImageBytes = null;
        _recognizedText = '';
        _isProcessing = true;
      });

      await _recognizeText(pickedFile);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка при выборе изображения: $e')),
      );
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _recognizeText(XFile imageFile) async {
    try {
      // Требуются language data файлы в assets/tessdata/
      // Например: assets/tessdata/rus.traineddata
      final text = await FlutterTesseractOcr.extractText(
        imageFile.path,
        language: 'rus+eng',
      );

      if (!mounted) return;

      setState(() {
        _recognizedText = text.isEmpty
            ? 'Текст не был распознан. Попробуйте другое изображение.'
            : text;
        _isProcessing = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка при распознавании текста: $e')),
      );
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: const Center(
        child: Text(
          'Выберите изображение для распознавания текста',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Распознавание текста'),
      ),
      body: Column(
        children: [
          // Изображение занимает 2/3 экрана
          Flexible(
            flex: 2,
            child: Builder(
              builder: (context) {
                if (kIsWeb) {
                  if (_webImageBytes == null) {
                    return _buildPlaceholder();
                  }

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        _webImageBytes!,
                        fit: BoxFit.cover,
                      ),
                      if (_isProcessing)
                        Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  );
                } else {
                  if (_imageFile == null) {
                    return _buildPlaceholder();
                  }

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        _imageFile!,
                        fit: BoxFit.cover,
                      ),
                      if (_isProcessing)
                        Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  );
                }
              },
            ),
          ),
          // Распознанный текст занимает 1/3 экрана
          Flexible(
            flex: 1,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border(
                  top: BorderSide(color: Colors.grey[300]!),
                ),
              ),
              child: _isProcessing
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _recognizedText.isEmpty
                      ? const Center(
                          child: Text(
                            'Распознанный текст появится здесь',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          child: Text(
                            _recognizedText,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: () => _pickImage(ImageSource.camera),
            tooltip: 'Сделать фото',
            child: const Icon(Icons.camera_alt),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: () => _pickImage(ImageSource.gallery),
            tooltip: 'Выбрать из галереи',
            child: const Icon(Icons.photo_library),
          ),
        ],
      ),
    );
  }
}

