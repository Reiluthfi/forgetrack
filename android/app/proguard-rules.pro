-keep class com.dexterous.** { *; }
-dontwarn com.dexterous.**
-keep class io.flutter.plugins.** { *; }
-keep class * extends java.util.ListResourceBundle {
    protected Object[][] getContents();
}