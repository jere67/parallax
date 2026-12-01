"""The Portfolio page (TDD §10): the agent's portfolio as Alpaca values it now (or at its last
mark when Alpaca cannot be asked), its equity curve against both baselines, the open positions
with their stops and theses, and the recent orders and closed trades. Every ticker links to the
decision trail behind it."""
import from "@jac/runtime" { Link }
import from "react" { useEffect }
import from "lucide-react" { ChevronRight }
import from dashboard.ui.rpc { get_performance, get_portfolio, list_runs }
import from dashboard.ui.glossary { Term }
import from dashboard.ui.AgentSetup { AgentSetup }
import from dashboard.ui.EquityChart { EquityChart }
import from dashboard.ui.format { MISSING, count, day_et, day_long, day_short, money, price, num, order_label, parse_day, pct, qty, signed_money, signed_pct, stamp_et, ticker_path, time_et, title, tone, weekday }

# How often an open page asks for the account's value again; the server reads Alpaca at most
# once a minute per portfolio (dashboard/live.jac).
glob LIVE_POLL_MS: int = 60000;
# A stock's asset class (models/assets.jac STOCKS; that module is server-side, since it uses `re`).
glob STOCKS: str = "us_equity";
import from dashboard.ui.parts {
    CARD,
    CARD_LIST,
    CARD_STEP,
    WIDE_ONLY,
    CardFigure,
    CardFigures,
    MoreCards,
    FROZEN_CELL,
    FROZEN_HEAD,
    ROW,
    TD,
    TD_NUM,
    TH,
    TH_NUM,
    Empty,
    ErrorBox,
    Delta,
    Loading,
    Overline,
    PILL_BASE,
    Panel,
    SEGMENTS,
    Segment,
    Stat,
    StatusBadge,
    TONE_QUIET
}
# Aliased: the endpoint bridge declares the wire classes under their own names.
import from models.views {
    OrderView as OrderData,
    PerformanceView as PerformanceData,
    PortfolioView as PortfolioData,
    PositionView as PositionData,
    RunSummary as RunData,
    Series as SeriesData
}

# A cell of the figures grid, on the panel fill over the grid's hairlines.
glob CELL: str = "min-w-0 bg-panel px-4 py-3.5";
glob SECTOR_CAP: float = 0.30;
glob STAT_ROWS: list[str] = ["Total return", "Sharpe", "Max drawdown", "Volatility"];
glob SHORT_LABELS: dict[str, str] = {"team": "Agent", "equal_weight": "Equal wt", "spy": "SPY"};
# The glossary entry behind each row and each benchmark column.
glob ROW_TERMS: dict[str, str] = {"Total return": "total return", "Sharpe": "sharpe", "Max drawdown": "max drawdown", "Volatility": "volatility"};
glob SERIES_TERMS: dict[str, str] = {"equal_weight": "equal weight", "spy": "spy"};
# Each column's heading takes its line's color on the chart beside it, so the two read together.
glob SERIES_DOTS: dict[str, str] = {"team": "--series-team", "equal_weight": "--series-ew", "spy": "--series-spy"};
# Buy-side and sell-side actions, as a run's summary counts them.
glob BUYS: list[str] = ["STRONG_BUY", "BUY", "ADD"];
glob SELLS: list[str] = ["STRONG_SELL", "SELL", "TRIM"];

def series_of(perf: PerformanceData | None, key: str) -> SeriesData | None {
    if perf is None {
        return None;
    }
    for s in perf.series {
        if s.key == key {
            return s;
        }
    }
    return None;
}

"""A decision trail's address, or "" when the decision's run is unknown."""
def trail_link(day: str, ticker: str) -> str {
    return "/app/runs/" + day + "/" + ticker_path(ticker) if day else "";
}

"""A position's ticker, linked to the decision that opened it: an option's is its stock's decision,
named first in its label ("AAPL $200 call, Dec 18, 2026"). A coin or an option is marked as an
add-on, since Parallax is built around S&P 500 stocks."""
def TickerCell(ticker: str, day: str, sub: str = "", label: str = "", asset_class: str = STOCKS) -> JsxElement {
    to = trail_link(day, label.split(" ")[0] if label else ticker);
    <div className="min-w-0">
        <div className="flex items-center gap-1.5">
            {if to {
                <Link to={to} className="font-semibold text-text hover:text-accent">{ticker}</Link>
            } else {
                <span className="font-semibold">{ticker}</span>
            }}
            {if asset_class != STOCKS {
                <span className={PILL_BASE + " " + TONE_QUIET}><Term term="add-on">Add-on</Term></span>
            }}
        </div>
        {if sub {
            <div className="truncate text-[11px] text-faint">{sub}</div>
        }}
    </div>
}

"""Stocks first, then the add-ons, each group in the order the server sent."""
def stocks_first(positions: list[PositionData]) -> list[PositionData] {
    return [p for p in positions if p.asset_class == STOCKS] + [p for p in positions if p.asset_class != STOCKS];
}

"""The newest weekday run, which covers stocks; a weekend run covers only the coins, an add-on.
The newest run of any kind when there is no weekday one."""
def latest_weekday(runs: list[RunData]) -> RunData | None {
    for r in runs {
        (y, m, d) = parse_day(r.run_date);
        if weekday(y, m, d) not in [0, 6] {
            return r;
        }
    }
    return runs[0] if len(runs) > 0 else None;
}

"""How many of `run`'s decisions were one of `actions`."""
def tally(run: RunData, actions: list[str]) -> int {
    total = 0;
    for a in actions {
        total = total + run.actions.get(a, 0);
    }
    return total;
}

"""One figure of the summary: what it is, the figure, and a line saying what it means."""
def GlanceFigure(label: any, value: str, note: any = None, tone_: str = "text-text") -> JsxElement {
    <div className="min-w-0 bg-panel px-3 py-3 sm:px-4 sm:py-4">
        <div className="text-[12px] font-medium leading-4 text-muted">{label}</div>
        <div className={"num mt-1.5 text-[20px] font-medium leading-7 tracking-[-0.01em] sm:text-[24px] sm:leading-8 " + tone_}>{value}</div>
        {if note {
            <div className="mt-1 text-[12px] leading-[18px] text-muted">{note}</div>
        }}
    </div>
}

"""The page's opening: one sentence on how the account has done, then four figures a newcomer can
read without the tables below. Each says which period it covers."""
def Summary(view: PortfolioData, perf: PerformanceData | None, latest: RunData | None) -> JsxElement {
    spy = series_of(perf, "spy");
    spy_return: float | None = spy.total_return if spy is not None else None;
    lead: float | None = None;
    if view.total_return is not None and spy_return is not None {
        lead = view.total_return - spy_return;
    }
    start = day_short(day_et(view.opened_at));
    cash_share: float | None = view.cash / view.equity if view.equity else None;
    adds = len([p for p in view.positions if p.asset_class != STOCKS]);
    sentence = "Since " + start + ", your agent's " + money(view.starting_cash, 0) + " paper account has become " + money(view.equity, 0) + ", " + signed_pct(view.total_return) + ".";
    if lead is not None {
        sentence = sentence + " Holding SPY, an S&P 500 fund, over the same days returned " + signed_pct(spy_return) + ", so your agent is " + ("ahead" if lead >= 0 else "behind") + " by " + num(abs(lead) * 100.0, 2) + " percentage points.";
    }
    <Panel
        title="At a glance"
        aside={<Link to="/guide#portfolio" className="text-[12px] font-medium text-accent hover:underline">How to read this page</Link>}
        pad={False}
        className="border-t-2 border-t-accent/70"
    >
        <p className="px-4 pb-1 pt-3.5 text-[14px] leading-[22px] text-text">{sentence}</p>
        <div className="mt-2.5 grid grid-cols-2 gap-px border-t border-line bg-line lg:grid-cols-4">
            <GlanceFigure
                label={<Term term="total return">{"Total return since " + start}</Term>}
                value={signed_pct(view.total_return)}
                tone_={tone(view.total_return)}
                note={signed_money(view.total_pnl) + " on " + money(view.starting_cash, 0) + " of starting cash"}
            />
            <GlanceFigure
                label={<Term term="against spy">Against the S&P 500</Term>}
                value={signed_pct(lead)}
                tone_={tone(lead)}
                note={("SPY returned " + signed_pct(spy_return) + " over the same days") if spy_return is not None else "Shows after the first close"}
            />
            <GlanceFigure
                label="What it holds"
                value={count(len(view.positions), "position")}
                note={pct(view.gross_exposure, 0) + " invested, " + pct(cash_share, 0) + " in cash" + ((", " + count(adds, "add-on")) if adds else "")}
            />
            {if latest is not None {
                <GlanceFigure
                    label={"Latest run, " + day_short(latest.run_date)}
                    value={count(tally(latest, BUYS), "buy") + ", " + count(tally(latest, SELLS), "sell")}
                    note={<>{count(latest.covered, "asset") + " researched. "}<Link to={"/app/runs/" + latest.run_date} className="font-medium text-accent hover:underline">See every decision</Link></>}
                />
            } else {
                <GlanceFigure label="Latest run" value="None yet" note="Your agent runs at 7:30 a.m. New York time on trading days."/>
            }}
        </div>
    </Panel>
}

"""The headline: the account's equity in the display face, and its change on the latest day,
labeled as that day's so it is never read as the return since the start."""
def Hero(view: PortfolioData) -> JsxElement {
    <div className="px-4 pt-4">
        <Overline><Term term="equity">Equity now</Term></Overline>
        <div className="mt-1 flex flex-wrap items-center gap-x-2.5 gap-y-1">
            <span className="display text-[40px] leading-[44px] text-text">{money(view.equity)}</span>
            <span className="inline-flex flex-wrap items-center gap-x-2 gap-y-1">
                <span className="text-[12px] text-muted"><Term term="today">{"Since yesterday's close" if view.live_at else "On " + day_short(view.last_day)}</Term></span>
                <Delta text={signed_pct(view.day_return)} value={view.day_return}/>
                <span className={"num text-[13px] font-medium " + tone(view.day_pnl)}>{signed_money(view.day_pnl)}</span>
            </span>
        </div>
    </div>
}

"""The figures under the chart, in one hairline grid: four cells, so every row fills at two and
at four across. The return since the start and the lead on SPY open the page, in the summary."""
def Figures(view: PortfolioData) -> JsxElement {
    drawdown = view.drawdown;
    open_pnl = 0.0;
    for p in view.positions {
        open_pnl = open_pnl + (p.pnl or 0.0);
    }
    cash_share: float | None = view.cash / view.equity if view.equity else None;
    <div className="grid grid-cols-2 gap-px border-t border-line bg-line sm:grid-cols-4">
        <div className={CELL}>
            <Stat
                label={<Term term="drawdown"/>}
                value={signed_pct(0.0 - drawdown) if drawdown is not None else MISSING}
                tone={"text-down" if drawdown is not None and drawdown > 0.0001 else "text-text"}
                sub={"Below the peak of " + money(view.peak_equity, 0)}
            />
        </div>
        <div className={CELL}>
            <Stat
                label={<Term term="invested"/>}
                value={pct(view.gross_exposure, 1)}
                sub={money(view.positions_value, 0) + " in positions"}
            />
        </div>
        <div className={CELL}>
            <Stat
                label={<Term term="unrealized">{"Unrealized gain"}</Term>}
                value={signed_money(open_pnl)}
                tone={tone(open_pnl)}
                sub={"On " + count(len(view.positions), "open position")}
            />
        </div>
        <div className={CELL}>
            <Stat label="Cash" value={money(view.cash)} sub={pct(cash_share, 1) + " of equity"}/>
        </div>
    </div>
}

def stat_value(s: SeriesData, row: str) -> str {
    if row == "Total return" {
        return signed_pct(s.total_return);
    }
    if row == "Sharpe" {
        return num(s.sharpe);
    }
    if row == "Max drawdown" {
        return signed_pct(0.0 - s.max_drawdown) if s.max_drawdown is not None else MISSING;
    }
    return pct(s.volatility, 1);
}

def stat_tone(s: SeriesData, row: str) -> str {
    return tone(s.total_return) if row == "Total return" else "text-text";
}

def StatsTable(perf: PerformanceData, view: PortfolioData) -> JsxElement {
    <Panel title="Against the benchmarks" aside={<span className="num">{"Since " + day_short(perf.start_day)}</span>} pad={False}>
        <div className="scroll-x">
            <table className="w-full max-md:[&_td]:px-2 max-md:[&_th]:px-2">
                <thead>
                    <tr>
                        <th className={TH}></th>
                        {for s in perf.series {
                            <th key={s.key} className={TH_NUM}>
                                <span style={{"color": "var(" + SERIES_DOTS.get(s.key, "--series-spy") + ")"}}>
                                    <Term term={SERIES_TERMS.get(s.key, "")}>{SHORT_LABELS.get(s.key, s.label)}</Term>
                                </span>
                            </th>
                        }}
                    </tr>
                </thead>
                <tbody>
                    {for row in STAT_ROWS {
                        <tr key={row} className={ROW}>
                            <td className="whitespace-nowrap border-b border-line/60 py-2.5 pl-4 pr-2 text-[13px] text-muted"><Term term={ROW_TERMS[row]}>{row}</Term></td>
                            {for s in perf.series {
                                <td key={s.key} className={TD_NUM + " " + stat_tone(s, row) + (" font-semibold" if s.key == "team" else "")}>
                                    {stat_value(s, row)}
                                </td>
                            }}
                        </tr>
                    }}
                </tbody>
            </table>
        </div>
        <p className="border-t border-line px-4 py-2.5 text-[12px] text-faint">
            {count(view.sessions, "session") + " since " + day_long(perf.start_day) + ". Each column is a whole-period figure, not today's. Sharpe and volatility are annualized from daily returns."}
        </p>
        <p className="flex items-start gap-2 border-t border-line px-4 py-2.5 text-[12px]">
            <span className={"mt-[5px] size-1.5 shrink-0 rounded-full " + ("bg-up" if view.bypasses == 0 and view.drift == 0 else "bg-down")}></span>
            <span className="text-muted">
                {"Ledger checks: " + count(view.bypasses, "order") + " outside the risk gate, " + count(view.drift, "position") + " drifted from the broker"}
            </span>
        </p>
    </Panel>
}

def by_weight(item: tuple[str, float]) -> float {
    return item[1];
}

def SectorExposure(positions: list[PositionData]) -> JsxElement {
    totals: dict[str, float] = {};
    for p in positions {
        totals[p.sector or "Unknown"] = totals.get(p.sector or "Unknown", 0.0) + (p.weight or 0.0);
    }
    ranked = sorted([(name, w) for (name, w) in totals.items()], key=by_weight, reverse=True);
    <Panel title="Sector exposure" aside={<span className="text-[11px] text-faint">Cap 30%</span>}>
        {if len(ranked) == 0 {
            <p className="text-[13px] text-muted">No open positions.</p>
        } else {
            <ul className="flex flex-col gap-2.5">
                {for (name, w) in ranked {
                    <li key={name} className="text-[12px]">
                        <div className="mb-1 flex items-baseline justify-between gap-3">
                            <span className="truncate text-muted">{name}</span>
                            <span className="num">{pct(w, 1)}</span>
                        </div>
                        <div className="relative h-1.5 rounded-full bg-panel-2">
                            <div
                                className={"absolute inset-y-0 left-0 rounded-full " + ("bg-warn" if w > SECTOR_CAP - 0.02 else "bg-accent")}
                                style={{"width": str(min(w / 0.4, 1.0) * 100) + "%"}}
                            ></div>
                            <div className="absolute inset-y-[-3px] w-px bg-line-strong" style={{"left": str(SECTOR_CAP / 0.4 * 100) + "%"}}></div>
                        </div>
                    </li>
                }}
            </ul>
        }}
    </Panel>
}

"""A position's thesis and the link to the decision trail behind it."""
def ThesisText(p: PositionData) -> JsxElement {
    <div>
        <Overline>Thesis</Overline>
        <p className="mt-1 text-[13px] leading-relaxed text-text">
            {p.thesis or "No thesis was recorded for this position."}
        </p>
    </div>
}

"""One open position on a phone: the figures that matter on a glance, and a button that opens
the thesis and the rest."""
def PositionCard(p: PositionData, opened: bool, toggle: Callable[[], None]) -> JsxElement {
    <li data-testid="position-card" className={CARD}>
        <div className="flex items-start justify-between gap-3">
            <TickerCell ticker={p.ticker} day={p.decision_day} sub={p.label or p.sector} label={p.label} asset_class={p.asset_class}/>
            <div className="shrink-0 text-right">
                <div className="num text-[13px]">{money(p.market_value, 0)}</div>
                <div className={"num text-[12px] " + tone(p.pnl_pct)}>{signed_pct(p.pnl_pct)}</div>
            </div>
        </div>
        <CardFigures>
            <CardFigure label="Weight">{pct(p.weight, 1)}</CardFigure>
            <CardFigure label="Unrealized" tone={tone(p.pnl)}>{signed_money(p.pnl)}</CardFigure>
            <CardFigure label="To stop">{pct(p.stop_distance, 1)}</CardFigure>
        </CardFigures>
        <button
            type="button"
            onClick={lambda { toggle(); }}
            className="press -mx-1 mt-1 inline-flex min-h-11 items-center gap-1 px-1 text-[12px] font-medium text-accent"
            aria-expanded={opened}
        >
            <ChevronRight
                size={14}
                className={"transition-[rotate] duration-150 ease-out motion-reduce:transition-none " + ("rotate-90" if opened else "")}
            />
            {"Thesis and details"}
        </button>
        {if opened {
            <div className="mt-1 flex flex-col gap-3">
                <ThesisText p={p}/>
                <CardFigures>
                    <CardFigure label="Qty">{qty(p.qty)}</CardFigure>
                    <CardFigure label="Avg cost">{price(p.avg_entry_price)}</CardFigure>
                    <CardFigure label="Last">{price(p.last_price)}</CardFigure>
                    <CardFigure label="Stop">{price(p.stop_price)}</CardFigure>
                    <CardFigure label="Time stop">{day_short(p.time_stop)}</CardFigure>
                    <CardFigure label="Opened">{day_short(day_et(p.opened_at))}</CardFigure>
                </CardFigures>
                {if p.decision_day {
                    <Link
                        to={trail_link(p.decision_day, p.ticker)}
                        className="inline-flex min-h-11 items-center text-[12px] font-medium text-accent"
                    >
                        {"Open the " + day_short(p.decision_day) + " decision trail"}
                    </Link>
                }}
            </div>
        }}
    </li>
}

def PositionsTable(held: list[PositionData]) -> JsxElement {
    has opened: str = "";

    positions = stocks_first(held);

    def toggle(ticker: str) {
        opened = "" if opened == ticker else ticker;
    }

    <Panel title="Open positions" aside={<span className="num">{count(len(positions), "position")}</span>} pad={False}>
        {if len(positions) == 0 {
            <p className="px-4 py-6 text-[13px] text-muted">No open positions.</p>
        } else {
            <div>
                <ul className={CARD_LIST}>
                    {for p in positions {
                        <PositionCard key={p.ticker} p={p} opened={opened == p.ticker} toggle={lambda { toggle(p.ticker); }}/>
                    }}
                </ul>
                <div className={"scroll-x " + WIDE_ONLY}>
                    <table className="w-full min-w-[960px]">
                        <thead>
                            <tr>
                                <th className={TH + FROZEN_HEAD}>Ticker</th>
                                <th className={TH_NUM}>Qty</th>
                                <th className={TH_NUM}>Avg cost</th>
                                <th className={TH_NUM}>Last</th>
                                <th className={TH_NUM}>Value</th>
                                <th className={TH_NUM}><Term term="weight">Weight</Term></th>
                                <th className={TH_NUM}><Term term="unrealized">Unrealized</Term></th>
                                <th className={TH_NUM}>Return</th>
                                <th className={TH_NUM}><Term term="stop">Stop</Term></th>
                                <th className={TH_NUM}>To stop</th>
                                <th className={TH_NUM}><Term term="time stop">Time stop</Term></th>
                                <th className={TH_NUM}>Opened</th>
                            </tr>
                        </thead>
                        <tbody>
                            {for p in positions {
                                <tr key={p.ticker} className={ROW + " group cursor-pointer"} onClick={lambda { toggle(p.ticker); }}>
                                    <td className={TD + FROZEN_CELL}>
                                        <div className="flex items-center gap-2">
                                            <button
                                                type="button"
                                                className="press -ml-1 grid size-6 shrink-0 place-items-center rounded-[4px] text-faint hover:bg-panel-2 hover:text-text"
                                                aria-expanded={opened == p.ticker}
                                                aria-label={"Thesis for " + p.ticker}
                                            >
                                                <ChevronRight
                                                    size={14}
                                                    className={"transition-[rotate] duration-150 ease-out motion-reduce:transition-none " + ("rotate-90" if opened == p.ticker else "")}
                                                />
                                            </button>
                                            <TickerCell ticker={p.ticker} day={p.decision_day} sub={p.label or p.sector} label={p.label} asset_class={p.asset_class}/>
                                        </div>
                                    </td>
                                    <td className={TD_NUM}>{qty(p.qty)}</td>
                                    <td className={TD_NUM}>{price(p.avg_entry_price)}</td>
                                    <td className={TD_NUM}>{price(p.last_price)}</td>
                                    <td className={TD_NUM}>{money(p.market_value, 0)}</td>
                                    <td className={TD_NUM}>{pct(p.weight, 1)}</td>
                                    <td className={TD_NUM + " " + tone(p.pnl)}>{signed_money(p.pnl)}</td>
                                    <td className={TD_NUM + " " + tone(p.pnl_pct)}>{signed_pct(p.pnl_pct)}</td>
                                    <td className={TD_NUM}>{price(p.stop_price)}</td>
                                    <td className={TD_NUM + " text-muted"}>{pct(p.stop_distance, 1)}</td>
                                    <td className={TD_NUM + " text-muted"}>{day_short(p.time_stop)}</td>
                                    <td className={TD_NUM + " text-muted"}>{day_short(day_et(p.opened_at))}</td>
                                </tr>
                                if opened == p.ticker {
                                    <tr key={p.ticker + "-thesis"} className="bg-panel-2/50">
                                        <td colSpan={12} className="border-b border-line/60 py-3.5 pl-12 pr-4">
                                            <div className="sticky left-12 max-w-[min(640px,calc(100vw-5rem))]">
                                                <ThesisText p={p}/>
                                            </div>
                                            {if p.decision_day {
                                                <Link
                                                    to={trail_link(p.decision_day, p.ticker)}
                                                    className="sticky left-12 mt-2 inline-block text-[12px] font-medium text-accent hover:underline"
                                                >
                                                    {"Open the " + day_short(p.decision_day) + " decision trail"}
                                                </Link>
                                            }}
                                        </td>
                                    </tr>
                                }
                            }}
                        </tbody>
                    </table>
                </div>
            </div>
        }}
    </Panel>
}

def side_tone(side: str) -> str {
    return "text-up" if side == "buy" else "text-down";
}

"""One order on a phone."""
def OrderCard(o: OrderData) -> JsxElement {
    <li data-testid="order-card" className={CARD} title={o.reject_reason}>
        <div className="flex items-start justify-between gap-3">
            <TickerCell ticker={o.ticker} day={o.run_day}/>
            <StatusBadge status={o.status} label={order_label(o.status, o.reject_reason)}/>
        </div>
        <p className="mt-1 text-[12px] text-muted">
            <span className={"font-semibold uppercase " + side_tone(o.side)}>{o.side}</span>
            {" " + title(o.purpose) + ("" if o.purpose == o.order_type else " · " + title(o.order_type)) + " · " + o.time_in_force.upper()}
        </p>
        <CardFigures>
            <CardFigure label="Price">{price(o.limit_price if o.limit_price is not None else o.stop_price)}</CardFigure>
            <CardFigure label="Filled">{qty(o.filled_qty) + " / " + qty(o.qty)}</CardFigure>
            <CardFigure label="Avg fill">{price(o.filled_avg_price)}</CardFigure>
        </CardFigures>
        <p className="num mt-2 text-[11px] text-faint">{stamp_et(o.submitted_at)}</p>
    </li>
}

def OrdersTable(orders: list[OrderData]) -> JsxElement {
    has shown: int = CARD_STEP;

    if len(orders) == 0 {
        return <p className="px-4 py-6 text-[13px] text-muted">No orders yet.</p>;
    }
    left = len(orders) - shown;
    <div>
        <ul className={CARD_LIST}>
            {for o in orders[:shown] {
                <OrderCard key={o.client_order_id} o={o}/>
            }}
        </ul>
        <MoreCards left={left} label={"Show " + count(min(left, CARD_STEP), "more order")} more={lambda { shown = shown + CARD_STEP; }}/>
        <div className={"max-h-[480px] overflow-auto overscroll-contain " + WIDE_ONLY}>
            <table className="w-full min-w-[900px]">
                <thead>
                    <tr>
                        <th className={TH + FROZEN_HEAD}>Ticker</th>
                        <th className={TH}>Submitted</th>
                        <th className={TH}>Side</th>
                        <th className={TH}>Purpose</th>
                        <th className={TH}>Type</th>
                        <th className={TH_NUM}>Price</th>
                        <th className={TH_NUM}>Filled</th>
                        <th className={TH_NUM}>Avg fill</th>
                        <th className={TH}>Status</th>
                    </tr>
                </thead>
                <tbody>
                    {for o in orders {
                        <tr key={o.client_order_id} className={ROW + " group"}>
                            <td className={TD + FROZEN_CELL}><TickerCell ticker={o.ticker} day={o.run_day}/></td>
                            <td className={TD + " num text-muted"}>{stamp_et(o.submitted_at)}</td>
                            <td className={TD + " font-semibold uppercase " + side_tone(o.side)}>{o.side}</td>
                            <td className={TD + " text-muted"}>{title(o.purpose)}</td>
                            <td className={TD + " text-muted"}>{title(o.order_type) + " · " + o.time_in_force.upper()}</td>
                            <td className={TD_NUM}>{price(o.limit_price if o.limit_price is not None else o.stop_price)}</td>
                            <td className={TD_NUM}>{qty(o.filled_qty) + " / " + qty(o.qty)}</td>
                            <td className={TD_NUM}>{price(o.filled_avg_price)}</td>
                            <td className={TD} title={o.reject_reason}><StatusBadge status={o.status} label={order_label(o.status, o.reject_reason)}/></td>
                        </tr>
                    }}
                </tbody>
            </table>
        </div>
    </div>
}

"""One closed trade on a phone."""
def ClosedCard(p: PositionData) -> JsxElement {
    <li data-testid="closed-card" className={CARD}>
        <div className="flex items-start justify-between gap-3">
            <TickerCell ticker={p.ticker} day={p.decision_day} sub={p.label or p.sector} label={p.label} asset_class={p.asset_class}/>
            <div className="shrink-0 text-right">
                <div className={"num text-[13px] " + tone(p.pnl)}>{signed_money(p.pnl)}</div>
                <div className={"num text-[12px] " + tone(p.pnl_pct)}>{signed_pct(p.pnl_pct)}</div>
            </div>
        </div>
        <CardFigures>
            <CardFigure label="Shares sold">{qty(p.entry_qty)}</CardFigure>
            <CardFigure label="Avg cost">{price(p.avg_entry_price)}</CardFigure>
            <CardFigure label="Exit">{price(p.exit_price)}</CardFigure>
        </CardFigures>
        <p className="num mt-2 text-[11px] text-faint">{day_short(day_et(p.opened_at)) + " to " + day_short(day_et(p.closed_at))}</p>
    </li>
}

def ClosedTable(closed: list[PositionData]) -> JsxElement {
    has shown: int = CARD_STEP;

    if len(closed) == 0 {
        return <p className="px-4 py-6 text-[13px] text-muted">No closed trades yet.</p>;
    }
    left = len(closed) - shown;
    <div>
        <ul className={CARD_LIST}>
            {for p in closed[:shown] {
                <ClosedCard key={p.ticker + p.opened_at} p={p}/>
            }}
        </ul>
        <MoreCards left={left} label={"Show " + count(min(left, CARD_STEP), "more closed trade")} more={lambda { shown = shown + CARD_STEP; }}/>
        <div className={"max-h-[480px] overflow-auto overscroll-contain " + WIDE_ONLY}>
            <table className="w-full min-w-[820px]">
                <thead>
                    <tr>
                        <th className={TH + FROZEN_HEAD}>Ticker</th>
                        <th className={TH_NUM}>Opened</th>
                        <th className={TH_NUM}>Closed</th>
                        <th className={TH_NUM}>Shares sold</th>
                        <th className={TH_NUM}>Avg cost</th>
                        <th className={TH_NUM}>Exit</th>
                        <th className={TH_NUM}><Term term="realized">Realized</Term></th>
                        <th className={TH_NUM}>Return</th>
                    </tr>
                </thead>
                <tbody>
                    {for p in closed {
                        <tr key={p.ticker + p.opened_at} className={ROW + " group"}>
                            <td className={TD + FROZEN_CELL}><TickerCell ticker={p.ticker} day={p.decision_day} sub={p.label or p.sector} label={p.label} asset_class={p.asset_class}/></td>
                            <td className={TD_NUM + " text-muted"}>{day_short(day_et(p.opened_at))}</td>
                            <td className={TD_NUM + " text-muted"}>{day_short(day_et(p.closed_at))}</td>
                            <td className={TD_NUM}>{qty(p.entry_qty)}</td>
                            <td className={TD_NUM}>{price(p.avg_entry_price)}</td>
                            <td className={TD_NUM}>{price(p.exit_price)}</td>
                            <td className={TD_NUM + " " + tone(p.pnl)}>{signed_money(p.pnl)}</td>
                            <td className={TD_NUM + " " + tone(p.pnl_pct)}>{signed_pct(p.pnl_pct)}</td>
                        </tr>
                    }}
                </tbody>
            </table>
        </div>
    </div>
}

"""Every order and closed trade: the detail a newcomer can skip, so it stays folded until asked for."""
def Activity(view: PortfolioData) -> JsxElement {
    has tab: str = "orders",
        shown: bool = False;

    if not shown {
        return <Panel
            title="Activity"
            aside={<button type="button" onClick={lambda { shown = True; }} className="press inline-flex min-h-11 items-center text-[12px] font-medium text-accent hover:underline md:min-h-0">Show orders and closed trades</button>}
        >
            <p className="text-[13px] leading-5 text-muted">
                {count(len(view.orders), "order") + " sent to the paper account and " + count(len(view.closed), "closed trade") + ", newest first."}
            </p>
        </Panel>;
    }
    tabs = <div className={SEGMENTS}>
        <Segment label="Orders" count={len(view.orders)} active={tab == "orders"} pick={lambda { tab = "orders"; }}/>
        <Segment label="Closed trades" count={len(view.closed)} active={tab == "closed"} pick={lambda { tab = "closed"; }}/>
    </div>;
    <Panel title="Activity" aside={tabs} pad={False}>
        {<OrdersTable orders={view.orders}/> if tab == "orders" else <ClosedTable closed={view.closed}/>}
    </Panel>
}

def:pub PortfolioPage -> JsxElement {
    has view: PortfolioData | None = None,
        perf: PerformanceData | None = None,
        latest: RunData | None = None,
        error: str = "";

    useEffect(lambda {
        active = True;
        async def load {
            try {
                fresh = await get_portfolio();
                if active { view = fresh; }
                found = await get_performance();
                if active { perf = found; }
                runs = await list_runs();
                if active { latest = latest_weekday(runs); }
            } except Exception as e {
                if active { error = str(e); }
            }
        }
        # Only the portfolio moves between closes; a hidden tab waits until it is looked at.
        async def refresh {
            page: any = document;
            if page.visibilityState != "visible" { return; }
            try {
                fresh = await get_portfolio();
                if active { view = fresh; }
            } except Exception { }
        }
        load();
        timer = setInterval(refresh, LIVE_POLL_MS);
        return lambda { active = False; clearInterval(timer); };
    }, []);

    if error {
        return <ErrorBox message={error}/>;
    }
    if view is None {
        return <Loading label="Loading the portfolio"/>;
    }
    if not view.started {
        return <AgentSetup/>;
    }

    <div className="rise flex flex-col gap-6">
        <header className="flex flex-col gap-2">
            <Overline className="num">{("Paper account · live at " + time_et(view.live_at)) if view.live_at else ("Paper account · " + day_long(view.last_day) + " close")}</Overline>
            <h1 className="display text-[36px] leading-10 text-text">Your portfolio</h1>
            <p className="max-w-[640px] text-[13px] leading-5 text-muted max-sm:hidden">
                {"What your agent's paper account is worth, how it compares with the market, and what it holds. A dotted word shows its meaning when you point at it or tap it, and the "}
                <Link to="/guide" className="font-medium text-accent hover:underline">guide</Link>
                {" explains how your agent decides."}
            </p>
        </header>
        <Summary view={view} perf={perf} latest={latest}/>
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-[minmax(0,1fr)_372px]">
            <Panel
                title="Value over time"
                aside={<span className="num">{"Since " + day_short(perf.start_day) if perf is not None and perf.started else ""}</span>}
                pad={False}
                fill={True}
            >
                <Hero view={view}/>
                {if perf is not None and perf.started {
                    <div className="flex flex-1 flex-col px-4 pb-4 pt-5">
                        <EquityChart series={perf.series} starting_cash={perf.starting_cash}/>
                    </div>
                }}
                <Figures view={view}/>
            </Panel>
            <div className="flex flex-col gap-6">
                {if perf is not None and perf.started {
                    <StatsTable perf={perf} view={view}/>
                }}
                <SectorExposure positions={view.positions}/>
            </div>
        </div>
        <PositionsTable held={view.positions}/>
        <Activity view={view}/>
    </div>
}
