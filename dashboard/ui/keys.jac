"""How to make each provider's key: the pages that make them and the steps there, shared by Settings,
where a reader pastes the keys, and the Guide, which walks a newcomer through them first."""
import from "lucide-react" { ExternalLink }
import from dashboard.ui.parts { TAP_QUIET }

# Where each provider makes its keys. A page that needs an account sends a signed-out visitor to
# sign in or sign up, then back to it.
glob:pub ALPACA_URL: str = "https://app.alpaca.markets/paper/dashboard/overview";
glob ALPACA_SIGNUP_URL: str = "https://app.alpaca.markets/signup";
glob:pub OPENROUTER_URL: str = "https://openrouter.ai/settings/keys";
glob OPENROUTER_CREDITS_URL: str = "https://openrouter.ai/settings/credits";
glob:pub FINNHUB_URL: str = "https://finnhub.io/dashboard";
glob FINNHUB_SIGNUP_URL: str = "https://finnhub.io/register";

"""How to make each provider's key, in order. A step's `href` is a page it names; `label` is its link text."""
glob:pub ALPACA_STEPS: list[dict[str, str]] = [
    {"text": "Sign up for Alpaca, or log in.", "label": "Sign up", "href": ALPACA_SIGNUP_URL},
    {"text": "Open the paper dashboard below. The account menu at the top left should say Paper, not Live."},
    {"text": "Under API Keys, choose Generate New Keys. Copy the key ID and the secret; Alpaca shows the secret only once."}
];
glob:pub OPENROUTER_STEPS: list[dict[str, str]] = [
    {"text": "Open the keys page below, and sign up or log in. An account is free."},
    {"text": "Choose Create Key, name it Parallax, and copy the key. OpenRouter shows it only once."},
    {"text": "Optional: buy the one-time $10 credit, which raises the free-model limit from 50 to 1,000 requests a day. A full run uses about 460, so without it each run covers fewer stocks.", "label": "Buy credits", "href": OPENROUTER_CREDITS_URL}
];
glob:pub FINNHUB_STEPS: list[dict[str, str]] = [
    {"text": "Sign up for a free Finnhub account, and confirm your email.", "label": "Sign up", "href": FINNHUB_SIGNUP_URL},
    {"text": "Open the dashboard below. Your API key is at the top; copy it."}
];

"""A link that opens a provider's page in a new tab."""
def:pub OutLink(href: str, children: any = None) -> JsxElement {
    <a href={href} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-1 font-medium text-accent hover:underline">
        {children}<ExternalLink size={11} strokeWidth={2} aria-hidden="true"/>
    </a>
}

"""The numbered steps to make a provider's key, then a button to the page that makes it."""
def:pub KeySteps(steps: list[dict[str, str]], url: str, url_label: str) -> JsxElement {
    <div className="flex flex-col gap-3">
        <ol className="flex flex-col gap-2">
            {for (i, step) in enumerate(steps) {
                <li key={i} className="flex gap-2 text-[12px] leading-[18px] text-muted">
                    <span className="num flex h-[18px] w-[18px] shrink-0 items-center justify-center rounded-full bg-accent/15 text-[11px] font-medium text-accent" aria-hidden="true">{str(i + 1)}</span>
                    <span>
                        {step["text"]}
                        {if step.get("href") { <span>{" "}<OutLink href={step["href"]}>{step["label"]}</OutLink></span> }}
                    </span>
                </li>
            }}
        </ol>
        <a href={url} target="_blank" rel="noopener noreferrer" className={TAP_QUIET + " w-full"}>
            {url_label}<ExternalLink size={13} strokeWidth={2} aria-hidden="true"/>
        </a>
    </div>
}
