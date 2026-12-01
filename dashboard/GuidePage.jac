"""The Guide (/guide): a newcomer's short read, open to anyone. What Parallax trades, how an agent
decides, how its performance is judged and what counts as a result, how to read the Portfolio
page, the steps from the demo to an agent of one's own, and every term the pages use.

Nothing here calls the server, so it loads as fast as the front page, and every section has an
anchor the app links to (the Portfolio page's "How to read this page" lands on #portfolio)."""
import from "@jac/runtime" { Link, jacIsLoggedIn }
import from dashboard.ui.brand { DISCLAIMER, DOCS_URL, PRODUCT, REPO_URL, ThemeSwitch, Wordmark }
import from dashboard.ui.glossary { TERMS }
import from dashboard.ui.keys { ALPACA_STEPS, ALPACA_URL, FINNHUB_STEPS, FINNHUB_URL, KeySteps, OPENROUTER_STEPS, OPENROUTER_URL }

glob SECTION: str = "scroll-mt-20 border-t border-line pt-10 first:border-t-0 first:pt-0";
glob HEADING: str = "display text-[30px] leading-[1.15] text-text sm:text-[36px]";
glob BODY: str = "mt-3 max-w-[62ch] text-[15px] leading-[1.65] text-muted";
glob PRIMARY: str = "press inline-flex min-h-11 items-center justify-center rounded-md bg-accent px-4 text-[13px] font-medium text-bg hover:opacity-90 md:min-h-9";
glob QUIET: str = "press inline-flex min-h-11 items-center justify-center rounded-md border border-line-strong px-4 text-[13px] font-medium text-text hover:bg-hover md:min-h-9";
glob LINK: str = "font-medium text-accent hover:underline";

# The sections, in order: anchor and title, for the contents list.
glob CONTENTS: list[tuple[str, str]] = [
    ("what", "What it is"),
    ("decide", "How your agent decides"),
    ("measure", "How performance is judged"),
    ("portfolio", "Reading your portfolio"),
    ("setup", "Get your own agent"),
    ("glossary", "Glossary")
];

# One morning, step by step: who acts, and what it does.
glob DECISION_STEPS: list[tuple[str, str]] = [
    ("The screen", "At 7:30 a.m. New York time, code narrows the S&P 500 to a shortlist of up to 15 stocks worth a closer look, ranked by momentum, trading volume, news, and upcoming earnings."),
    ("Research", "AI research agents gather each stock's prices, SEC filings, earnings dates, and news, and every claim keeps a link to its source."),
    ("Five specialists vote", "Five AI analysts read that research, each from one angle: fundamentals, technicals, news, the economy, and money flow. Each votes three times, so a view it is unsure of shows as spread."),
    ("Your policy decides", "The votes average into a score from -1 to +1. Your policy turns it into an action: buy only above your buy bar, sell below your sell bar, and hold in between."),
    ("The Arbiter checks", "A separate reviewer tests every proposed buy against the evidence. It can block a buy, but never push the panel higher."),
    ("The risk gate sizes it", "Code, not AI, sizes each order within fixed limits: no position over 10% of the account, no sector over 30%, and no new buys while the account is 10% below its recent peak."),
    ("Orders and the score", "At 9:45 a.m. the orders go to your paper account, if you turned trading on. At 4:30 p.m. the account is marked against two benchmarks.")
];

def Contents -> JsxElement {
    <nav aria-label="Contents" className="lg:sticky lg:top-24 lg:self-start">
        <p className="text-[11px] font-medium uppercase tracking-[0.05em] text-faint">On this page</p>
        <ol className="mt-3 flex flex-wrap gap-x-4 gap-y-2 text-[13px] lg:flex-col lg:gap-2">
            {for (anchor, name) in CONTENTS {
                <li key={anchor}><a href={"#" + anchor} className="text-muted transition-colors duration-150 hover:text-text">{name}</a></li>
            }}
        </ol>
    </nav>
}

def What -> JsxElement {
    <section id="what" className={SECTION}>
        <h2 className={HEADING}>What it is</h2>
        <p className={BODY}>{PRODUCT + " is an AI investment committee for S&P 500 stocks. Each trading morning it researches a shortlist, its specialists vote, and your rules decide what it buys and sells, on a simulated Alpaca paper account with pretend money. It is a student project for learning, not financial advice."}</p>
        <div className="mt-5 grid max-w-[62ch] gap-3 sm:grid-cols-2">
            <div className="rounded-md border border-line border-l-2 border-l-up bg-panel px-4 py-3">
                <p className="text-[13px] font-medium text-text">The core: S&P 500 stocks</p>
                <p className="mt-1 text-[13px] leading-5 text-muted">Every agent researches and trades these. The benchmarks are built from them.</p>
            </div>
            <div className="rounded-md border border-line border-l-2 border-l-[var(--series-spy)] bg-panel px-4 py-3">
                <p className="text-[13px] font-medium text-text">Optional add-ons: crypto and options</p>
                <p className="mt-1 text-[13px] leading-5 text-muted">Off for a new account. Turn them on in Settings. The demo account has them on, and marks them "Add-on".</p>
            </div>
        </div>
    </section>
}

def Decide -> JsxElement {
    <section id="decide" className={SECTION}>
        <h2 className={HEADING}>How your agent decides</h2>
        <p className={BODY}>Seven steps run every trading morning, and each one leaves a record. Open any decision on the Runs page to follow it back to its sources.</p>
        <ol className="mt-6 flex max-w-[66ch] flex-col">
            {for (i, (name, what)) in enumerate(DECISION_STEPS) {
                <li key={name} className="relative flex gap-4 pb-6 last:pb-0">
                    <span className="num z-[1] grid size-7 shrink-0 place-items-center rounded-full border border-accent/50 bg-panel text-[12px] font-medium text-accent">{str(i + 1)}</span>
                    {if i < len(DECISION_STEPS) - 1 {
                        <span className="absolute bottom-0 left-[13.5px] top-7 w-px bg-line-strong" aria-hidden="true"></span>
                    }}
                    <div className="pt-0.5">
                        <h3 className="text-[15px] font-medium leading-6 text-text">{name}</h3>
                        <p className="mt-0.5 text-[14px] leading-[1.6] text-muted">{what}</p>
                    </div>
                </li>
            }}
        </ol>
    </section>
}

def Measure -> JsxElement {
    <section id="measure" className={SECTION}>
        <h2 className={HEADING}>How performance is judged</h2>
        <p className={BODY}>An agent only earns its keep if it beats doing something simple. Every close, the account is compared with two benchmarks that start with the same cash on the same day:</p>
        <ul className="mt-4 flex max-w-[62ch] flex-col gap-3 text-[14px] leading-[1.6] text-muted">
            <li className="border-l-2 border-[var(--series-spy)] pl-3"><span className="font-medium text-text">SPY, bought and held.</span> The S&P 500 as a single fund. Beating it means the agent's choices added something.</li>
            <li className="border-l-2 border-[var(--series-ew)] pl-3"><span className="font-medium text-text">The equal-weight shortlist.</span> Each day's shortlist, bought in equal amounts. Beating it means the specialists, the Arbiter, and the risk gate picked well within the list.</li>
        </ul>
        <p className={BODY}>The Results page goes further. It scores each specialist's votes once the window they named has passed, checks whether the Arbiter's blocks helped, and gives every figure a 95% interval. With a few weeks of data most intervals are wide, and the page says "Not enough data" rather than show a number that means nothing.</p>
        <div className="mt-5 max-w-[62ch] rounded-md border border-warn/35 bg-warn/10 px-4 py-3 text-[13px] leading-5 text-text">
            <span className="font-semibold text-warn">Demo history is not a result.</span>
            {" The demo account's weeks of trading are made up: invented prices and votes run through the real rules, so the pages have something to show. Only an account's own paper trading counts. The Results page labels which one you are looking at."}
        </div>
    </section>
}

"""One figure of the Portfolio page and what it says."""
def Reading(name: str, children: any = None) -> JsxElement {
    <div className="grid gap-1 border-t border-line py-3 first:border-t-0 sm:grid-cols-[180px_minmax(0,1fr)] sm:gap-4">
        <dt className="text-[14px] font-medium text-text">{name}</dt>
        <dd className="text-[14px] leading-[1.6] text-muted">{children}</dd>
    </div>
}

def PortfolioHelp -> JsxElement {
    <section id="portfolio" className={SECTION}>
        <h2 className={HEADING}>Reading your portfolio</h2>
        <p className={BODY}>The Portfolio page shows several returns, and each one names the period it covers:</p>
        <dl className="mt-4 max-w-[66ch]">
            <Reading name="Total return since…">The whole period since the account started, from its starting cash. This is the number that matters.</Reading>
            <Reading name="On Nov 27, or since yesterday's close">One day's change only, next to the account's current value.</Reading>
            <Reading name="On the chart">The return since the start at whichever close you point at. The line above the chart names that day.</Reading>
            <Reading name="Against the S&P 500">Your total return minus SPY's over the same days. Above zero, your agent is ahead.</Reading>
        </dl>
        <p className={BODY}>Below those, "Against the benchmarks" compares whole-period risk and return, and the positions table lists what the account holds, each with a stop that caps its loss. Orders and closed trades stay folded under Activity until you open them. Point at, or tap, any dotted word for its meaning.</p>
    </section>
}

"""One step of setting up an agent: a number, what to do, and how."""
def SetupStep(number: int, title: str, children: any = None) -> JsxElement {
    <li className="flex gap-4 border-t border-line py-5 first:border-t-0">
        <span className="num grid size-7 shrink-0 place-items-center rounded-full bg-accent text-[13px] font-medium text-bg">{str(number)}</span>
        <div className="min-w-0 flex-1">
            <h3 className="text-[15px] font-medium leading-7 text-text">{title}</h3>
            <div className="mt-1 text-[14px] leading-[1.6] text-muted">{children}</div>
        </div>
    </li>
}

def Setup(signed_in: bool) -> JsxElement {
    <section id="setup" className={SECTION}>
        <h2 className={HEADING}>Get your own agent</h2>
        <p className={BODY}>About fifteen minutes, all of it free. Your agent runs on your own accounts, so its research and its trades are yours alone. Each key is checked when you enter it, stored encrypted, and never shown again.</p>
        <ol className="mt-4 max-w-[66ch]">
            <SetupStep number={1} title="Create a Parallax account">
                <p>An email and a password of at least 8 characters. You land in Settings, where the keys go.</p>
                <div className="mt-3">
                    <Link to={"/app/settings" if signed_in else "/signup"} className={PRIMARY}>{"Open Settings" if signed_in else "Create your account"}</Link>
                </div>
            </SetupStep>
            <SetupStep number={2} title="Get an Alpaca paper key (required, free)">
                <p className="mb-3">Market data, and the paper account your agent trades. Live accounts are refused.</p>
                <div className="rounded-md border border-line bg-panel-2 p-3"><KeySteps steps={ALPACA_STEPS} url={ALPACA_URL} url_label="Open Alpaca's paper dashboard"/></div>
            </SetupStep>
            <SetupStep number={3} title="Get an OpenRouter key (required, free to start)">
                <p className="mb-3">The AI models your agent thinks with. A free key runs smaller daily runs; a one-time $10 credit allows full ones.</p>
                <div className="rounded-md border border-line bg-panel-2 p-3"><KeySteps steps={OPENROUTER_STEPS} url={OPENROUTER_URL} url_label="Open OpenRouter's keys page"/></div>
            </SetupStep>
            <SetupStep number={4} title="Get a Finnhub key (optional, free)">
                <p className="mb-3">Fundamentals, earnings dates, and analyst views. Skip it, and those show as gaps the specialists do not vote on.</p>
                <div className="rounded-md border border-line bg-panel-2 p-3"><KeySteps steps={FINNHUB_STEPS} url={FINNHUB_URL} url_label="Open Finnhub's dashboard"/></div>
            </SetupStep>
            <SetupStep number={5} title="Paste the keys in Settings, and start a run">
                <p>Choose "Check and connect", then "Start today's run", or wait for 7:30 tomorrow morning. A run takes about half an hour. Your agent only researches until you turn on paper trading in Settings.</p>
            </SetupStep>
        </ol>
        <p className={BODY}>
            {"Stuck? The "}
            <a href={DOCS_URL + "guide/your-agent"} className={LINK}>full setup guide</a>
            {" covers every case."}
        </p>
    </section>
}

def Glossary -> JsxElement {
    <section id="glossary" className={SECTION}>
        <h2 className={HEADING}>Glossary</h2>
        <dl className="mt-4 grid max-w-[66ch] gap-x-8 sm:grid-cols-2">
            {for (key, name, meaning) in TERMS {
                <div key={key} className="border-t border-line py-3">
                    <dt className="text-[14px] font-medium text-text">{name}</dt>
                    <dd className="mt-0.5 text-[13px] leading-5 text-muted">{meaning}</dd>
                </div>
            }}
        </dl>
    </section>
}

def:pub GuidePage -> JsxElement {
    signed_in: bool = jacIsLoggedIn();

    <div className="flex min-h-dvh flex-col">
        <header className="sticky top-0 z-20 border-b border-line bg-bg/90 pt-[env(safe-area-inset-top)] backdrop-blur-md">
            <div className="mx-auto flex h-16 max-w-[1200px] items-center gap-4 px-4 sm:px-6 lg:px-8">
                <Wordmark/>
                <div className="ml-auto flex items-center gap-1.5 sm:gap-2.5">
                    <ThemeSwitch/>
                    {if signed_in {
                        <Link to="/app" className={PRIMARY + " whitespace-nowrap"}>Open your agent</Link>
                    } else {
                        <>
                            <Link to="/demo" className="press inline-flex min-h-11 items-center whitespace-nowrap rounded-md px-3 text-[13px] font-medium text-text hover:bg-hover md:min-h-9">
                                <span className="sm:hidden">Demo</span><span className="hidden sm:inline">Browse the demo</span>
                            </Link>
                            <Link to="/signup" className={PRIMARY + " whitespace-nowrap"}>
                                <span className="sm:hidden">Sign up</span><span className="hidden sm:inline">Create account</span>
                            </Link>
                        </>
                    }}
                </div>
            </div>
        </header>
        <main className="mx-auto w-full max-w-[1200px] flex-1 px-4 pb-20 pt-10 sm:px-6 sm:pt-14 lg:px-8">
            <p className="text-[13px] font-medium text-accent">The guide</p>
            <h1 className="display mt-2 max-w-[20ch] text-[44px] leading-[1.05] text-text sm:text-[56px]">{"How " + PRODUCT + " works, in ten minutes"}</h1>
            <p className="mt-4 max-w-[60ch] text-[16px] leading-[1.6] text-muted">What your agent does each morning, how to tell whether it is any good, and how to set up your own.</p>
            <div className="mt-10 grid gap-10 lg:grid-cols-[200px_minmax(0,1fr)] lg:gap-16">
                <Contents/>
                <div className="flex min-w-0 flex-col gap-10">
                    <What/>
                    <Decide/>
                    <Measure/>
                    <PortfolioHelp/>
                    <Setup signed_in={signed_in}/>
                    <Glossary/>
                </div>
            </div>
        </main>
        <footer className="border-t border-line">
            <div className="mx-auto flex max-w-[1200px] flex-col gap-3 px-4 py-6 pb-[calc(1.5rem+env(safe-area-inset-bottom))] text-[12px] leading-[18px] text-faint sm:flex-row sm:items-start sm:justify-between sm:gap-8 sm:px-6 lg:px-8">
                <p className="max-w-2xl">{DISCLAIMER}</p>
                <p className="flex shrink-0 gap-4">
                    <a href={DOCS_URL} className="transition-colors duration-150 hover:text-text">Docs</a>
                    <a href={REPO_URL} className="transition-colors duration-150 hover:text-text">Source</a>
                </p>
            </div>
        </footer>
    </div>
}
