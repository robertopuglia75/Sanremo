# Sanremo

App Flutter per Android e Web. La pagina iniziale è vuota. Il backend previsto è un progetto Supabase dedicato, diverso da altri progetti.

## Setup locale

1. Copia `.env.example` in `.env`.
2. Inserisci `SUPABASE_URL` e `SUPABASE_ANON_KEY` del progetto Supabase di Sanremo (dashboard → Project Settings → API).
3. `flutter pub get`, poi `flutter run`.

In locale le chiavi si leggono da `.env`. Il file non va committato.

## Vercel

Importa il repository come progetto Vercel nuovo. La build è in `vercel.json`: output `build/web`, chiavi passate con `--dart-define`.

Nel progetto Vercel imposta le variabili d'ambiente `SUPABASE_URL` e `SUPABASE_ANON_KEY` del database di Sanremo.
