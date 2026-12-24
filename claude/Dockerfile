# Toolchain for claude-build.sh: Flutter version pinned like upstream's release workflow, JDK 21, SQLite for the tests
FROM ghcr.io/cirruslabs/flutter:3.24.5
RUN apt-get update && apt-get install -y --no-install-recommends openjdk-21-jdk-headless sqlite3 libsqlite3-dev
ENV JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
RUN flutter config --no-analytics --jdk-dir "$JAVA_HOME" >/dev/null && (yes | sdkmanager "platforms;android-35" "platforms;android-34" "build-tools;34.0.0" >/dev/null)
