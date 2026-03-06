# Loan Momentum

AI-powered loan portfolio analysis and comparison tool built for the **nCino** platform on Salesforce.

## Overview

Loan Momentum enables financial institutions to compare baseline vs. proposed loan facilities, run AI-driven analysis, and generate professional reports — all within their existing nCino/Salesforce environment.

### Key Features

- **Baseline Capture** — Automatic snapshotting of loan facility data at key lifecycle events via trigger on `LLC_BI__Product_Package__c`
- **Side-by-Side Comparison** — Visual comparison of baseline vs. proposed terms with change highlighting across parent and child loan facilities
- **AI-Powered Analysis** — Six built-in analysis templates (Metrics Dashboard, Risk Analysis, Comparison Summary, Executive Report, Compliance Check, Anomaly Detection) powered by OpenAI or Azure OpenAI
- **Interactive AI Chat** — Conversational follow-up questions on loan data with full audit trail
- **Print Reports** — Visualforce-based print-ready reports for loan comparisons and AI analysis results
- **Admin Configuration** — Custom settings for AI providers, prompt templates, display preferences, and caching

## Architecture

| Layer | Technology | Components |
|-------|-----------|------------|
| UI | Lightning Web Components | 7 LWC components + 1 Aura app |
| Backend | Apex | 11 production classes, 1 trigger |
| Data | Custom Objects | 5 objects (AI Config, Prompts, Results, App Config, Cache) |
| Reporting | Visualforce | 2 print pages |
| Security | Permission Sets | Admin + View Only access levels |

## Prerequisites

- Salesforce org with **nCino** (LLC_BI) package installed (v2.4045+)
- Salesforce API version **65.0**
- OpenAI or Azure OpenAI API key for AI features

## Installation

### Option 1: Salesforce CLI

```bash
# Clone this repository
git clone https://github.com/FabianACN2026/changeview-innovationorg.git
cd changeview-innovationorg

# Authenticate to your org
sf org login web -a myorg

# Deploy source
sf project deploy start -o myorg

# Assign permission sets
sf org assign permset -n Loan_Momentum_Configuration -o myorg
sf org assign permset -n Loan_Momentum_View_Only -o myorg
```

### Option 2: Package Install

Contact your Salesforce administrator for the managed package installation URL.

## Configuration

1. **AI Provider Setup** — Navigate to the Loan Momentum admin tab and configure your OpenAI or Azure OpenAI credentials
2. **Prompt Templates** — Customize or add AI analysis prompt templates via `AI_Prompt_Template__c`
3. **Display Settings** — Configure which loan fields appear in comparisons via `Loan_Momentum_Config__c`
4. **Permission Sets** — Assign `Loan_Momentum_Configuration` (admin) or `Loan_Momentum_View_Only` (read-only) to users

## Project Structure

```
force-app/main/default/
├── classes/           # Apex controllers, services, and test classes
├── lwc/               # 7 Lightning Web Components
├── aura/              # Aura print application wrapper
├── objects/           # 5 custom objects with fields
├── pages/             # 2 Visualforce print pages
├── triggers/          # Baseline capture trigger
├── permissionsets/    # Admin and View Only permission sets
└── tabs/              # Custom tabs
```

## Development

```bash
# Install dependencies
npm install

# Run linting
npm run lint

# Run tests
npm run test

# Deploy to scratch org
sf project deploy start -o scratch-org
```

## Documentation

See the [docs/](docs/) folder for detailed guides:

- [Admin Guide](docs/ADMIN_GUIDE.md) — Installation, configuration, and maintenance
- [User Guide](docs/USER_GUIDE.md) — End-user documentation
- [Security Guide](docs/SECURITY_GUIDE.md) — Security model and hardening
- [Release Notes](docs/RELEASE_NOTES.md) — Version history and changelog
- [Known Limitations](docs/KNOWN_LIMITATIONS.md) — Current limitations and workarounds

## License

Proprietary. All rights reserved.
