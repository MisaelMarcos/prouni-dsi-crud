FROM ghcr.io/cirruslabs/flutter:stable AS build

WORKDIR /app

COPY pubspec.* ./
RUN flutter pub get

COPY . .
RUN flutter test

ARG FIREBASE_API_KEY=""
ARG FIREBASE_APP_ID=""
ARG FIREBASE_MESSAGING_SENDER_ID=""
ARG FIREBASE_PROJECT_ID=""
ARG FIREBASE_AUTH_DOMAIN=""
ARG FIREBASE_STORAGE_BUCKET=""
ARG ML_API_URL="https://prouni-pisi3-ml.onrender.com"
ARG SUPABASE_URL=""
ARG SUPABASE_ANON_KEY=""
ARG SUPABASE_BUCKET="fotos"

RUN flutter build web --release \
  --dart-define=FIREBASE_API_KEY=${FIREBASE_API_KEY} \
  --dart-define=FIREBASE_APP_ID=${FIREBASE_APP_ID} \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=${FIREBASE_MESSAGING_SENDER_ID} \
  --dart-define=FIREBASE_PROJECT_ID=${FIREBASE_PROJECT_ID} \
  --dart-define=FIREBASE_AUTH_DOMAIN=${FIREBASE_AUTH_DOMAIN} \
  --dart-define=FIREBASE_STORAGE_BUCKET=${FIREBASE_STORAGE_BUCKET} \
  --dart-define=ML_API_URL=${ML_API_URL} \
  --dart-define=SUPABASE_URL=${SUPABASE_URL} \
  --dart-define=SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY} \
  --dart-define=SUPABASE_BUCKET=${SUPABASE_BUCKET}

FROM nginx:alpine

COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
