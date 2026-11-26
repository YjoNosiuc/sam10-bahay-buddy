version: 1.3.19
cache: true
interface:
  customWelcome: 'Kumusta! I am Bahay Buddy, the Santa Lucia Homes FAQ assistant. Ask me about projects, prices, reservations and moving in. (Demo data - all invented.)'
  endpointsMenu: false
  modelSelect: false
  parameters: false
  presets: false
  bookmarks: false
  multiConvo: false
  agents: { use: false, create: false, share: false, public: false }
  prompts: { use: false, create: false, share: false, public: false }
  mascot: false
  privacyPolicy: { externalUrl: 'https://example.invalid/privacy', openNewTab: true }
  termsOfService: { externalUrl: 'https://example.invalid/terms', openNewTab: true }
endpoints:
  google:
    titleModel: gemini-3.5-flash-lite
modelSpecs:
  enforce: true
  prioritize: true
  list:
    - name: bahay-buddy
      label: Bahay Buddy
      default: true
      description: Real estate FAQ assistant (invented demo data)
      preset:
        endpoint: google
        model: gemini-3.5-flash-lite
        temperature: 0.2
        promptPrefix: |
{{PROMPT}}
