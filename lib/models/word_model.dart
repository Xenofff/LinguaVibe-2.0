// ignore_for_file: experimental_member_use
import 'package:isar/isar.dart';

part 'word_model.g.dart';

@collection
class WordModel {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  String lemma = '';

  String originalWord = '';
  String translation = '';
  String grammar = '';
  String exampleSentence = '';
  String contextSentence = '';

  int box = 0;
  DateTime nextReview = DateTime.now();
  int reviewCount = 0;
  DateTime createdAt = DateTime.now();
  DateTime updatedAt = DateTime.now();

  bool isMastered = false;

  // Пустой конструктор для Isar
  WordModel();

  // Именованный конструктор для удобного создания в ReaderScreen
  WordModel.create({
    required this.lemma,
    required this.originalWord,
    required this.translation,
    required this.grammar,
    required this.exampleSentence,
    required this.contextSentence,
  }) {
    createdAt = DateTime.now();
    updatedAt = DateTime.now();
    nextReview = DateTime.now();
  }
}