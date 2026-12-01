"""Plain-language definitions of the financial and system terms the pages use, and `Term`, which
puts one behind a word: a dotted underline that shows its definition on hover, focus, or tap.

The definition is a popover, so it sits in the top layer: a scrolling table cannot clip it, and
it is placed beside its word by hand, since CSS anchor positioning is not yet in every browser.
The Guide page (dashboard/GuidePage.jac) lists every entry, so a reader can also look one up."""
import from "react" { useId }

"""Each entry: its key (lowercase), the name the Guide shows, and what it means."""
glob:pub TERMS: list[tuple[str, str, str]] = [
    ("equity", "Equity", "Everything the account is worth now: its cash plus the market value of every open position."),
    ("today", "Today's change", "How much the account moved since the previous trading day's 4 p.m. close, in dollars and as a share of equity."),
    ("total return", "Total return", "How much the account has gained or lost since it started trading, as a share of its starting cash. It counts cash, open positions, and closed trades."),
    ("spy", "SPY", "A fund that tracks the S&P 500. Buying it on day one and holding it is the simplest benchmark: an agent that cannot beat it added nothing."),
    ("equal weight", "Equal-weight shortlist", "The second benchmark: each day's shortlist of researched stocks, bought in equal amounts. It shows whether the agent picked well within its own list."),
    ("against spy", "Against SPY", "Your total return minus SPY's over the same days. Above zero means your agent is ahead of simply holding the S&P 500."),
    ("drawdown", "Drawdown", "How far the account sits below its highest close. The risk gate stops new buys while it is 10% or more below its peak of the last three months."),
    ("max drawdown", "Max drawdown", "The largest fall from a high to a later low over the whole period. Smaller is safer."),
    ("sharpe", "Sharpe ratio", "Return per unit of risk: the average daily return divided by how much daily returns swing, scaled to a year. Above 1 is good, but over a few weeks it is a rough guide."),
    ("volatility", "Volatility", "How much daily returns swing, scaled to a year. Higher means a bumpier ride."),
    ("invested", "Invested", "The share of equity held in positions rather than cash."),
    ("unrealized", "Unrealized gain", "Gain or loss on positions still open. It becomes realized only when they are sold."),
    ("realized", "Realized gain", "Gain or loss locked in by selling."),
    ("weight", "Weight", "A position's share of the account's equity."),
    ("stop", "Stop", "A standing order to sell if the price falls to this level, which caps the loss on a position."),
    ("time stop", "Time stop", "The date the agent sells a position that has not worked out, whatever its price."),
    ("sector cap", "Sector cap", "No sector may hold more than 30% of equity, so one industry's bad day cannot sink the account."),
    ("session", "Session", "One trading day. The account is marked at each session's close."),
    ("shortlist", "Shortlist", "The up to 15 S&P 500 stocks the screen picks each morning for full research, out of about 500."),
    ("specialists", "Specialists", "Five AI analysts, each reading the research from one angle: fundamentals, technicals, news, macro, and money flow. Each votes from strong sell to strong buy."),
    ("score", "Score", "The specialists' votes averaged, from -1 (sell) to +1 (buy)."),
    ("agreement", "Agreement", "The share of specialists on the same side as the score. Low agreement means the panel is split."),
    ("arbiter", "Arbiter", "A reviewer that checks each proposed buy against the evidence. It can block the panel, but never push it higher."),
    ("risk gate", "Risk gate", "Code, not AI, that sizes every order within fixed limits (position size, sector cap, drawdown halt) and refuses any that breaks them."),
    ("policy", "Policy", "Your rules: how high the score must be to buy, when to sell or trim, and limits such as the largest position."),
    ("paper", "Paper account", "A simulated brokerage account at Alpaca with pretend money. Orders behave like real ones, but no real money moves."),
    ("add-on", "Add-on", "Crypto and options are optional extras. Parallax is built around S&P 500 stocks; an account trades the others only if it opts in."),
    ("interval", "95% interval", "The range the true value likely falls in, given how few days there are. A result is clear only when the whole range sits above or below zero."),
    ("excess return", "Excess return", "Your agent's return minus a benchmark's, over the same days."),
    ("hit rate", "Hit rate", "How often a specialist's buy or sell call turned out right, once the window it named had passed."),
    ("calibration", "Calibration", "Whether a specialist is right about as often as its stated confidence says. A gap under 10 points is well calibrated.")
];

glob MEANINGS: dict[str, str] = {key: meaning for (key, name, meaning) in TERMS};
glob NAMES: dict[str, str] = {key: name for (key, name, meaning) in TERMS};
# The gap between a word and its definition, the definition's widest, and its least margin to the
# window's edge.
glob GAP: int = 6;
glob WIDTH: int = 288;
glob EDGE: int = 12;

"""What `key` means, or "" for a word the glossary does not hold."""
def:pub meaning_of(key: str) -> str {
    return MEANINGS.get(key.lower(), "");
}

"""A word with its definition behind it. `term` names the entry; the word shown is `children`, or
the entry's own name. A word the glossary does not hold shows plain."""
def:pub Term(term: str, children: any = None, className: str = "") -> JsxElement {
    has word: Ref[HTMLButtonElement] = Ref(),
        tip: Ref[HTMLDivElement] = Ref();
    tip_id = useId();
    meaning = meaning_of(term);
    label: any = children if children else NAMES.get(term.lower(), term);

    if not meaning {
        return <span className={className}>{label}</span>;
    }

    def place {
        w: any = word.current;
        t: any = tip.current;
        if w is None or t is None or not t.showPopover {
            return;
        }
        view: any = window;
        box = w.getBoundingClientRect();
        width = min(WIDTH, view.innerWidth - 2 * EDGE);
        t.style.width = str(width) + "px";
        t.style.left = str(max(EDGE, min(box.left, view.innerWidth - width - EDGE))) + "px";
        if not t.matches(":popover-open") {
            t.showPopover();
        }
        # Below the word, or above it when the window has no room underneath.
        high = t.offsetHeight;
        below = box.bottom + GAP;
        t.style.top = str(below if below + high <= view.innerHeight - EDGE else max(EDGE, box.top - high - GAP)) + "px";
    }

    def close {
        t: any = tip.current;
        if t is not None and t.hidePopover and t.matches(":popover-open") {
            t.hidePopover();
        }
    }

    def on_key(e: KeyboardEvent) {
        if e.key == "Escape" {
            close();
        }
    }

    <span className={"inline " + className}>
        <button
            ref={word}
            type="button"
            aria-describedby={tip_id}
            onMouseEnter={place}
            onMouseLeave={close}
            onFocus={place}
            onBlur={close}
            onClick={place}
            onKeyDown={on_key}
            className="cursor-help text-inherit underline decoration-current/45 decoration-dotted decoration-1 underline-offset-[3px] [font:inherit] [letter-spacing:inherit] [text-transform:inherit] hover:decoration-current/80 focus-visible:rounded-[2px] focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent"
        >
            {label}
        </button>
        <div
            ref={tip}
            id={tip_id}
            role="tooltip"
            popover="manual"
            className="fixed inset-auto m-0 rounded-md border border-line-strong bg-overlay px-3 py-2 text-left text-[12px] font-normal normal-case leading-[18px] tracking-normal text-text shadow-overlay"
        >
            <span className="font-medium">{NAMES.get(term.lower(), term)}</span>
            <span className="text-muted">{" " + meaning}</span>
        </div>
    </span>
}
