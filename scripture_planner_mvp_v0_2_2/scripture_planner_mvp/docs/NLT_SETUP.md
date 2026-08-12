# NLT API setup

The New Living Translation is copyrighted. Scripture Planner routes NLT requests through a Supabase Edge Function so the private provider key is never embedded in the Android or Windows app.

In MVP 0.2, “installing” NLT means enabling protected online access. It does **not** download or redistribute the complete NLT Bible for unrestricted offline use.

## 1. Obtain permission and an API key

Register for the official NLT API and review the current display, attribution, request, caching, commercial-use, and offline-storage terms. Do not use an anonymous test key in a distributed app.

## 2. Create and link a Supabase project

```powershell
supabase login
supabase link --project-ref YOUR_PROJECT_REF
```

## 3. Store the provider key as a server secret

```powershell
supabase secrets set NLT_API_KEY=YOUR_NLT_API_KEY
```

## 4. Deploy the included function

```powershell
supabase functions deploy nlt-passage
```

## 5. Launch Flutter with public Supabase configuration

The project URL and publishable key are client configuration. The NLT provider key remains only in the Edge Function.

```powershell
flutter run -d windows `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

After launch, open Settings or a reading, select NLT, and use the download/enable icon.

## Production checklist

- Confirm exact NLT display, attribution, caching, quotation, audio-reading, and commercial-use permissions.
- Do not add full offline NLT installation unless the license expressly allows it.
- Add user authentication or device-level rate limiting to the Edge Function.
- Avoid logging private notes, imported plan text, or unnecessary user identifiers.
- Add the required copyright notice to the version selector and reader.
- Cache only the amount and duration explicitly permitted by the provider agreement.
