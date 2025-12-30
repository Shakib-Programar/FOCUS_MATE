import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class SpiritualQuote {
  final String text;
  final String source;
  final String reference;
  final String religion;
  final String moodCategory;

  SpiritualQuote({
    required this.text,
    required this.source,
    required this.reference,
    required this.religion,
    required this.moodCategory,
  });

  factory SpiritualQuote.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SpiritualQuote(
      text: data['text'] ?? '',
      source: data['source'] ?? '',
      reference: data['reference'] ?? '',
      religion: data['religion'] ?? '',
      moodCategory: data['moodCategory'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'text': text,
      'source': source,
      'reference': reference,
      'religion': religion,
      'moodCategory': moodCategory,
    };
  }
}

class SpiritualQuotesService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _random = Random();

  // Collection reference
  CollectionReference get _quotesCollection =>
      _firestore.collection('spiritual_quotes');

  // Get mood category from score
  String getMoodCategory(int score) {
    if (score <= 2) return 'low';
    if (score == 3) return 'medium';
    return 'high';
  }

  // Fetch quotes from Firestore
  Future<List<SpiritualQuote>> getQuotes({
    required String religion,
    required String moodCategory,
  }) async {
    try {
      final snapshot = await _quotesCollection
          .where('religion', isEqualTo: religion)
          .where('moodCategory', isEqualTo: moodCategory)
          .get();

      if (snapshot.docs.isEmpty) {
        return _getLocalQuotes(religion, moodCategory);
      }

      return snapshot.docs
          .map((doc) => SpiritualQuote.fromFirestore(doc))
          .toList();
    } catch (e) {
      // Fallback to local quotes if Firebase fails
      return _getLocalQuotes(religion, moodCategory);
    }
  }

  // Get a random quote
  Future<SpiritualQuote> getRandomQuote({
    required String religion,
    required int moodScore,
  }) async {
    final moodCategory = getMoodCategory(moodScore);
    final quotes = await getQuotes(
      religion: religion,
      moodCategory: moodCategory,
    );
    return quotes[_random.nextInt(quotes.length)];
  }

  // Seed initial quotes to Firestore
  Future<void> seedQuotesToFirestore() async {
    final batch = _firestore.batch();

    // Islamic quotes
    final islamicQuotes = [
      // Low mood
      SpiritualQuote(
        text: 'Verily, with hardship comes ease.',
        source: 'Quran',
        reference: 'Surah Ash-Sharh 94:6',
        religion: 'Islam',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text: 'Do not lose hope, nor be sad.',
        source: 'Quran',
        reference: 'Surah Al-Imran 3:139',
        religion: 'Islam',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text: 'Allah does not burden a soul beyond that it can bear.',
        source: 'Quran',
        reference: 'Surah Al-Baqarah 2:286',
        religion: 'Islam',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text:
            'And whoever puts their trust in Allah, He will be enough for them.',
        source: 'Quran',
        reference: 'Surah At-Talaq 65:3',
        religion: 'Islam',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text: 'Indeed, Allah is with the patient.',
        source: 'Quran',
        reference: 'Surah Al-Baqarah 2:153',
        religion: 'Islam',
        moodCategory: 'low',
      ),
      // Medium mood
      SpiritualQuote(
        text: 'And He found you lost and guided you.',
        source: 'Quran',
        reference: 'Surah Ad-Duha 93:7',
        religion: 'Islam',
        moodCategory: 'medium',
      ),
      SpiritualQuote(
        text: 'So remember Me; I will remember you.',
        source: 'Quran',
        reference: 'Surah Al-Baqarah 2:152',
        religion: 'Islam',
        moodCategory: 'medium',
      ),
      SpiritualQuote(
        text: 'The best among you are those who have the best character.',
        source: 'Hadith',
        reference: 'Sahih Bukhari',
        religion: 'Islam',
        moodCategory: 'medium',
      ),
      SpiritualQuote(
        text: 'Speak good or remain silent.',
        source: 'Hadith',
        reference: 'Sahih Bukhari & Muslim',
        religion: 'Islam',
        moodCategory: 'medium',
      ),
      // High mood
      SpiritualQuote(
        text: 'If you are grateful, I will surely increase you in favor.',
        source: 'Quran',
        reference: 'Surah Ibrahim 14:7',
        religion: 'Islam',
        moodCategory: 'high',
      ),
      SpiritualQuote(
        text: 'Which of the favors of your Lord will you deny?',
        source: 'Quran',
        reference: 'Surah Ar-Rahman 55:13',
        religion: 'Islam',
        moodCategory: 'high',
      ),
      SpiritualQuote(
        text: 'He is with you wherever you are.',
        source: 'Quran',
        reference: 'Surah Al-Hadid 57:4',
        religion: 'Islam',
        moodCategory: 'high',
      ),
      SpiritualQuote(
        text:
            'The strong believer is better than the weak believer, but there is good in both.',
        source: 'Hadith',
        reference: 'Sahih Muslim',
        religion: 'Islam',
        moodCategory: 'high',
      ),
    ];

    // Hindu quotes
    final hinduQuotes = [
      // Low mood
      SpiritualQuote(
        text: 'You have the right to work, but never to the fruit of work.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 2, Verse 47',
        religion: 'Hindu',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text: 'The soul is neither born, and nor does it die.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 2, Verse 20',
        religion: 'Hindu',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text:
            'When meditation is mastered, the mind is unwavering like the flame of a lamp in a windless place.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 6, Verse 19',
        religion: 'Hindu',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text:
            'There is neither this world, nor the world beyond. Happiness comes to one who doubts not.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 4, Verse 40',
        religion: 'Hindu',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text:
            'Even if you are the most sinful of sinners, you will cross over all sin by the boat of knowledge.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 4, Verse 36',
        religion: 'Hindu',
        moodCategory: 'low',
      ),
      // Medium mood
      SpiritualQuote(
        text: 'Yoga is the journey of the self, through the self, to the self.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 6, Verse 20',
        religion: 'Hindu',
        moodCategory: 'medium',
      ),
      SpiritualQuote(
        text: 'Set thy heart upon thy work, but never on its reward.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 2, Verse 47',
        religion: 'Hindu',
        moodCategory: 'medium',
      ),
      SpiritualQuote(
        text:
            'The mind is restless and difficult to restrain, but it is subdued by practice.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 6, Verse 35',
        religion: 'Hindu',
        moodCategory: 'medium',
      ),
      SpiritualQuote(
        text: 'A person can rise through the efforts of his own mind.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 6, Verse 5',
        religion: 'Hindu',
        moodCategory: 'medium',
      ),
      // High mood
      SpiritualQuote(
        text: 'I am the beginning, middle, and end of all beings.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 10, Verse 20',
        religion: 'Hindu',
        moodCategory: 'high',
      ),
      SpiritualQuote(
        text:
            'Whatever happened, happened for the good. Whatever is happening, is happening for the good.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 2',
        religion: 'Hindu',
        moodCategory: 'high',
      ),
      SpiritualQuote(
        text:
            'The wise see that there is action in the midst of inaction and inaction in the midst of action.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 4, Verse 18',
        religion: 'Hindu',
        moodCategory: 'high',
      ),
      SpiritualQuote(
        text:
            'He who has no attachments can really love others, for his love is pure and divine.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 2, Verse 64',
        religion: 'Hindu',
        moodCategory: 'high',
      ),
    ];

    // Add all quotes to batch
    for (final quote in [...islamicQuotes, ...hinduQuotes]) {
      final docRef = _quotesCollection.doc();
      batch.set(docRef, quote.toFirestore());
    }

    await batch.commit();
  }

  // Local fallback quotes
  List<SpiritualQuote> _getLocalQuotes(String religion, String moodCategory) {
    final allQuotes = <SpiritualQuote>[
      // Islamic - Low
      SpiritualQuote(
        text: 'Verily, with hardship comes ease.',
        source: 'Quran',
        reference: 'Surah Ash-Sharh 94:6',
        religion: 'Islam',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text: 'Do not lose hope, nor be sad.',
        source: 'Quran',
        reference: 'Surah Al-Imran 3:139',
        religion: 'Islam',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text: 'Allah does not burden a soul beyond that it can bear.',
        source: 'Quran',
        reference: 'Surah Al-Baqarah 2:286',
        religion: 'Islam',
        moodCategory: 'low',
      ),
      // Islamic - Medium
      SpiritualQuote(
        text: 'And He found you lost and guided you.',
        source: 'Quran',
        reference: 'Surah Ad-Duha 93:7',
        religion: 'Islam',
        moodCategory: 'medium',
      ),
      SpiritualQuote(
        text: 'So remember Me; I will remember you.',
        source: 'Quran',
        reference: 'Surah Al-Baqarah 2:152',
        religion: 'Islam',
        moodCategory: 'medium',
      ),
      // Islamic - High
      SpiritualQuote(
        text: 'If you are grateful, I will surely increase you in favor.',
        source: 'Quran',
        reference: 'Surah Ibrahim 14:7',
        religion: 'Islam',
        moodCategory: 'high',
      ),
      SpiritualQuote(
        text: 'He is with you wherever you are.',
        source: 'Quran',
        reference: 'Surah Al-Hadid 57:4',
        religion: 'Islam',
        moodCategory: 'high',
      ),
      // Hindu - Low
      SpiritualQuote(
        text: 'You have the right to work, but never to the fruit of work.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 2, Verse 47',
        religion: 'Hindu',
        moodCategory: 'low',
      ),
      SpiritualQuote(
        text: 'The soul is neither born, and nor does it die.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 2, Verse 20',
        religion: 'Hindu',
        moodCategory: 'low',
      ),
      // Hindu - Medium
      SpiritualQuote(
        text: 'Yoga is the journey of the self, through the self, to the self.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 6, Verse 20',
        religion: 'Hindu',
        moodCategory: 'medium',
      ),
      SpiritualQuote(
        text:
            'The mind is restless and difficult to restrain, but it is subdued by practice.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 6, Verse 35',
        religion: 'Hindu',
        moodCategory: 'medium',
      ),
      // Hindu - High
      SpiritualQuote(
        text:
            'Whatever happened, happened for the good. Whatever is happening, is happening for the good.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 2',
        religion: 'Hindu',
        moodCategory: 'high',
      ),
      SpiritualQuote(
        text: 'I am the beginning, middle, and end of all beings.',
        source: 'Bhagavad Gita',
        reference: 'Chapter 10, Verse 20',
        religion: 'Hindu',
        moodCategory: 'high',
      ),
    ];

    return allQuotes
        .where((q) => q.religion == religion && q.moodCategory == moodCategory)
        .toList();
  }
}
