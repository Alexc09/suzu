/// English names of the languages Whisper can detect, by its language code.
///
/// This is the model's fixed vocabulary (from openai/whisper
/// `tokenizer.py`), not tunable data. Screens show names through
/// `languageName(code, l10n)` in lib/core/l10n/language_name.dart (one ARB key
/// per code); this map stays only until the features are switched over, and
/// a test checks the two agree.
const Map<String, String> whisperLanguageNames = {
  'en': 'English', 'zh': 'Chinese', 'de': 'German', 'es': 'Spanish', //
  'ru': 'Russian', 'ko': 'Korean', 'fr': 'French', 'ja': 'Japanese',
  'pt': 'Portuguese', 'tr': 'Turkish', 'pl': 'Polish', 'ca': 'Catalan',
  'nl': 'Dutch', 'ar': 'Arabic', 'sv': 'Swedish', 'it': 'Italian',
  'id': 'Indonesian', 'hi': 'Hindi', 'fi': 'Finnish', 'vi': 'Vietnamese',
  'he': 'Hebrew', 'uk': 'Ukrainian', 'el': 'Greek', 'ms': 'Malay',
  'cs': 'Czech', 'ro': 'Romanian', 'da': 'Danish', 'hu': 'Hungarian',
  'ta': 'Tamil', 'no': 'Norwegian', 'th': 'Thai', 'ur': 'Urdu',
  'hr': 'Croatian', 'bg': 'Bulgarian', 'lt': 'Lithuanian', 'la': 'Latin',
  'mi': 'Maori', 'ml': 'Malayalam', 'cy': 'Welsh', 'sk': 'Slovak',
  'te': 'Telugu', 'fa': 'Persian', 'lv': 'Latvian', 'bn': 'Bengali',
  'sr': 'Serbian', 'az': 'Azerbaijani', 'sl': 'Slovenian', 'kn': 'Kannada',
  'et': 'Estonian', 'mk': 'Macedonian', 'br': 'Breton', 'eu': 'Basque',
  'is': 'Icelandic', 'hy': 'Armenian', 'ne': 'Nepali', 'mn': 'Mongolian',
  'bs': 'Bosnian', 'kk': 'Kazakh', 'sq': 'Albanian', 'sw': 'Swahili',
  'gl': 'Galician', 'mr': 'Marathi', 'pa': 'Punjabi', 'si': 'Sinhala',
  'km': 'Khmer', 'sn': 'Shona', 'yo': 'Yoruba', 'so': 'Somali',
  'af': 'Afrikaans', 'oc': 'Occitan', 'ka': 'Georgian', 'be': 'Belarusian',
  'tg': 'Tajik', 'sd': 'Sindhi', 'gu': 'Gujarati', 'am': 'Amharic',
  'yi': 'Yiddish', 'lo': 'Lao', 'uz': 'Uzbek', 'fo': 'Faroese',
  'ht': 'Haitian Creole', 'ps': 'Pashto', 'tk': 'Turkmen', 'nn': 'Nynorsk',
  'mt': 'Maltese', 'sa': 'Sanskrit', 'lb': 'Luxembourgish', 'my': 'Myanmar',
  'bo': 'Tibetan', 'tl': 'Tagalog', 'mg': 'Malagasy', 'as': 'Assamese',
  'tt': 'Tatar', 'haw': 'Hawaiian', 'ln': 'Lingala', 'ha': 'Hausa',
  'ba': 'Bashkir', 'jw': 'Javanese', 'su': 'Sundanese', 'yue': 'Cantonese',
};

/// The English name for a Whisper code, or the code itself if unknown.
/// Old: new screens use `languageName` from lib/core/l10n instead.
String whisperLanguageName(String code) => whisperLanguageNames[code] ?? code;
