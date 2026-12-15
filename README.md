<div align="center">
  <img src="Tideleaf/Assets.xcassets/AppIcon.appiconset/StudyCoach.png" width="84" alt="An open book with a golden star and a blue checkmark">
  <h1>AI Study Coach · AI 自学教练</h1>
  <p>Turn a learning goal into short lessons, practice questions and a review schedule that adapts to your answers.</p>
  <p>iPhone and iPad · SwiftUI · iOS 17+ · Version 0.3.0 in development</p>
  <p><a href="README.zh-Hans.md">简体中文</a> · <a href="Docs/Privacy.md">Data and privacy</a> · <a href="LICENSE">AGPL-3.0-only</a></p>
</div>

## A lesson in three steps

Why does a straw look bent in a glass of water? The included four-lesson course lets you explore refraction without an account or an internet connection.

1. **Plan.** Start with the sample course, write your own lessons, or ask an AI tutor to build a course around your goal and what you already know.
2. **Practice.** Change the angle of a light ray, choose an answer and record how confident you are. Check the explanation or ask the tutor for a different example.
3. **Review.** Missed questions return immediately. Correct answers with low confidence come back sooner than answers you know well.

<p align="center">
  <img src="Docs/Previews/Connect.png" width="30%" alt="First launch with options for a provider key, account credits or offline learning">
  <img src="Docs/Previews/Phone.png" width="30%" alt="A four-lesson learning path with prerequisites">
  <img src="Docs/Previews/Lesson.png" width="30%" alt="A multiple-choice question and confidence slider">
</p>

On a wide iPad layout, the lesson and exercise scroll independently. Narrowing the window keeps the answer, confidence level and experiment setting in progress.

<p align="center">
  <img src="Docs/Previews/TabletDark.png" width="90%" alt="Dark appearance with a refraction experiment next to the quiz">
</p>

*These are macOS renders of shared SwiftUI content in Simplified Chinese. The iOS system navigation bars are outside these previews.* The app also supports Traditional Chinese, English, Japanese and Korean.

## AI access and privacy

- **Offline learning** includes the sample course, manual lessons, grading, notes and scheduled review. Supported devices can also run Apple's on-device model.
- **Remote tutoring** offers 23 provider and region presets, including OpenAI, Anthropic, Google, DeepSeek and Qwen. Choose a service and enter your own API key. OpenRouter also supports browser authorization. [Provider setup and model list](Docs/Providers.md) (Chinese).
- **Learner control.** Projects stay on the device. The app asks before sending learning content to a remote provider and stores verified credentials in the device Keychain. Connection checks send a fixed test message and may use provider credits. [What gets shared](Docs/Privacy.md).

### Planned ChatGPT integration

We want learners to sign in with ChatGPT and, where eligible, authorize use of their plan for course planning, practice questions and follow-up explanations. This integration is pending platform access. The current OpenAI connection uses a developer API key.

## Pricing model

The free tier supports one project at a time. A monthly subscription or a one-time lifetime purchase unlocks additional projects. Existing work remains accessible if a subscription expires. Each AI provider handles its own usage charges. App purchases do not include model credits.

## Run the project

1. Open [Tideleaf.xcodeproj](Tideleaf.xcodeproj) in Xcode 26 or later. Tideleaf is the internal project name.
2. Choose the `Tideleaf` scheme and an iPhone or iPad simulator running iOS 17 or later. The `Tideleaf-StoreKit` scheme uses local test products.
3. Select offline study on first launch and open the sample course. An API key is optional.

For the shared macOS preview and local checks, use a Mac with Swift 6.3, the macOS 26 SDK and Python 3.

```sh
scripts/test.sh
scripts/mac-preview.sh
scripts/First-Use.command
```

The first-use preview runs with temporary data. Connecting to a remote model still makes a real request. Run `scripts/ios-check.sh` with a full Xcode installation and available iPhone and iPad simulators for UI testing. See [build and release notes](Docs/Release.md) (Chinese).

## Source and attribution

This independent Swift adaptation ports selected lesson dependency and quiz grading rules from [LearnHarness v0.8.0](https://github.com/amosblomqvist/learnharness/tree/0aecb368fd47d4ad679949664c581cff74f9cce2). The mobile interface, icon and product identity are original to this project.

The source is licensed under the [GNU Affero General Public License, version 3 only](LICENSE). See [NOTICE](NOTICE) for credits and changes. The app includes a source archive accessible from Settings without a purchase. Run `scripts/package-source.sh` to create it locally.
