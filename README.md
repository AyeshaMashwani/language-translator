# 🌍 Language Translator App

A beautiful, modern language translation app built with Flutter featuring glassmorphism design, voice input, text-to-speech, and translation history.

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)

## ✨ Features

### 🎨 Beautiful UI
- **Glassmorphism Design** - Stunning frosted glass effects with blur and transparency
- **Sage Green Theme** - Calming, nature-inspired color palette
- **Responsive Layout** - Adapts perfectly to mobile, tablet, desktop, and web
- **Smooth Animations** - Polished transitions and micro-interactions
- **Clean Minimal Icons** - Professional Material Design icons throughout

### 🚀 Core Features
- **Real-time Translation** - Instant translation via the unofficial Google Translate web endpoint (`translator` package, no API key, can be rate-limited)
- **Auto-Translate Mode** - Automatic translation with debouncing (500ms)
- **English ⇄ Italian** - Focused language pair with a swap button

### 🎤 Advanced Features
- **Speech-to-Text** - Voice input for hands-free translation
- **Text-to-Speech** - Listen to translations with native pronunciation
- **Copy & Paste** - Quick clipboard actions for input and output
- **Translation History** - Persistent storage of up to 50 recent translations
- **Favorites System** - Mark important translations with hearts
- **Character Counter** - Real-time character count display
- **Input Limit** - Up to 5000 characters per translation
- **Dark Mode** - Light / dark theme, remembered on the device
- **Conversation Mode** - Two people talk, each message is translated for the other (typed or spoken) and can be read out loud
- **Scan Text from a Photo (OCR)** - Camera or gallery, text is read with Google ML Kit (Android / iOS app only)
- **Word Meaning** - Select or type a word to see its dictionary meaning (free dictionaryapi.dev, no key)
- **Share** - Share the translation from the Android / iOS share sheet (copies to clipboard on web/desktop)
- **Speaker Speed** - 0.5x to 1.5x, remembered on the device
- **History Tools** - Search, favorites filter, swipe to delete (with undo) and clear all

### 📱 Platform Support
- ✅ Android
- ✅ iOS
- ✅ Web
- ✅ Windows
- ✅ macOS
- ✅ Linux

## 📸 Screenshots

<img src="docs/language_translator.gif" height="446" width="243" />

The app features:
- Gradient sage green background (light → medium → mint)
- Frosted glass cards with blur effects
- Side-by-side input/output on wide screens
- Stacked layout on mobile devices
- Expandable history section with gradient avatars
- Color-coded action buttons


## 🎯 Usage

### Basic Translation
1. Type or paste text in the input field (max 5000 characters)
2. Tap "Translate" or wait for auto-translate
3. Use the swap button to translate the other way (Italian → English)

### Other Tools
- **Word meaning:** select a word in the input box (or leave it empty to use the last word) and tap the book icon
- **Scan text:** tap the scanner icon, take a photo or pick one from the gallery (Android / iOS)
- **Conversation mode:** tap the chat icon in the top bar, pick who is speaking, then type or use the mic
- **Speaker speed:** tap the speed chip next to the speaker button
- **History:** search, filter favorites, swipe a row left to delete it, or use the sweep icon to clear all

### Voice Input
1. Tap the microphone button
2. Speak your text
3. Translation happens automatically if auto-translate is enabled

### Text-to-Speech
1. After translation appears
2. Tap the speaker icon to hear the pronunciation

### History Management
1. All translations are automatically saved
2. Tap any history item to reuse it
3. Tap the heart icon to mark as favorite
4. Tap the copy icon to copy the translation

### Keyboard Shortcuts
- Tap Done on the keyboard to translate
- Copy/Paste with standard shortcuts (Ctrl+C/V or Cmd+C/V)


### Key Components

- **TranslatorPage**: Stateful widget managing translation state
- **_GlassCard**: Glassmorphism effect with BackdropFilter
- **_LanguageDropdown**: Custom dropdown for language selection
- **Translation Logic**: Google Translate API integration
- **History Storage**: SharedPreferences for persistence
- **Speech Integration**: speech_to_text & flutter_tts

## 🎨 Theme Customization

The app uses a sage green color scheme:

```dart
Primary Colors:
- Light Sage: #9DC88D
- Medium Sage: #7FB069
- Mint Green: #A8D5BA

Accent Colors:
- Light backgrounds: #E8F5E3, #D4E8D0
- Dark text: #5A7C4A, #4A6B3F
- Clear button: #FFE8E0 / #B85C50
```

To change the theme, modify the gradient colors in `main.dart`:
```dart
gradient: LinearGradient(
  colors: [Color(0xFF9DC88D), Color(0xFF7FB069), Color(0xFFA8D5BA)],
)
```


## 🐛 Known Issues

1. **SharedPreferences on Web**: May show `MissingPluginException` on first hot restart. Do a full restart to resolve.
2. **Speech-to-Text**: Not available on all platforms. The app gracefully handles unavailability.
3. **BackdropFilter Performance**: May be slower on older devices. Consider reducing blur values if needed.
4. **Unofficial translation endpoint**: Google can rate-limit or block it at any time. For production use, switch to the official Cloud Translation API.


## 👨‍💻 Author
@kanizadev

Created with ❤️ using Flutter

## 🙏 Acknowledgments

- Google Translate (used through the unofficial `translator` package)
- Flutter team for the amazing framework
- Material Design for beautiful icons
- All open-source package contributors

## 📞 Support

If you encounter any issues or have questions:
- Open an issue on GitHub
- Check the Flutter documentation
- Review the package documentation for dependencies

---

**Star ⭐ this repository if you find it helpful!**
