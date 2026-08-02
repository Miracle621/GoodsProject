# goods-project

## Introduction

`goods-project` is an e-commerce mobile application project developed based on the HarmonyOS/OpenHarmony platform. The project adopts a modular architecture design and includes functional modules such as product display, user personal center, and settings.

## Project Structure

```
goods-project/
├── AppScope/                 # Application global configuration resources
│   ├── app.json5            # Application configuration file
│   └── resources/           # Global resources (images, strings, etc.)
├── entry/                    # Main application module
│   ├── src/main/ets/
│   │   ├── entryability/    # Entry ability (EntryAbility)
│   │   ├── entrybackupability/ # Backup ability
│   │   ├── model/           # Data models
│   │   │   ├── CategoryModel.ets   # Category model
│   │   │   ├── GoodsModel.ets       # Goods model
│   │   │   ├── MineModel.ets        # Personal center model
│   │   │   ├── ProfileModel.ets     # Configuration file model
│   │   │   └── SwiperModel.ets      # Carousel model
│   │   ├── pages/           # Pages
│   │   │   └── Index.ets    # Home page / Entry page
│   │   ├── view/            # Page views
│   │   │   ├── HomePage.ets     # Home page
│   │   │   ├── MinePage.ets     # Personal center page
│   │   │   ├── ProfilePage.ets  # Profile page
│   │   │   ├── SettingPage.ets  # Settings page
│   │   │   └── AboutPage.ets    # About page
│   │   └── viewmodel/       # ViewModels
│   │       ├── ViewHomeModel.ets
│   │       └── ViewMineModel.ets
│   └── resources/           # Module resources
├── hvigor/                  # Build configuration
└── build-profile.json5      # Build configuration
```

## Main Functional Modules

### 1. Home Page (HomePage)
- Product display
- Carousel functionality
- Product category browsing

### 2. Personal Center (MinePage)
- User information display
- Common function entry points

### 3. Profile Page (ProfilePage)
- User profile editing

### 4. Settings Page (SettingPage)
- Application setting options

### 5. About Page (AboutPage)
- Application related information display

## Technology Stack

- **Development Framework**: HarmonyOS/OpenHarmony
- **Development Language**: ArkTS
- **Build Tool**: hvigor
- **Architecture Pattern**: MVVM (Model-View-ViewModel)

## Development Environment Requirements

- HarmonyOS SDK
- hvigor build tool
- DevEco Studio IDE

## Build and Run

1. Open the project using DevEco Studio
2. Connect to a physical device or start the emulator
3. Click the run button or execute the `hvigor build` command to build
4. Install and run the application on the device

## Resource Description

The project includes the following types of resources:
- `base/media/`: Image resources (background images, avatars, etc.)
- `base/element/`: Element resources such as strings and colors
- `rawfile/`: Raw file resources
- `dark/`: Dark theme resources

## Testing

The project contains unit test cases, located in the `entry/src/test/` directory, which can be executed via hvigor commands.

## License

This project complies with an open source license agreement.