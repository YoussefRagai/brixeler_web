import type { InitialCilEntry } from "@/lib/adminDeals";

type Props = {
  submissions: InitialCilEntry[];
  available: boolean;
};

const formatCurrency = (amount?: string | null) => {
  if (amount == null || amount === "") return "—";
  const numeric = Number(amount);
  if (!Number.isFinite(numeric)) return "—";
  return numeric.toLocaleString("en-EG", {
    style: "currency",
    currency: "EGP",
    maximumFractionDigits: 0,
  });
};

const formatTimestamp = (value?: string | null) => {
  if (!value) return "—";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return "—";
  return date.toLocaleString("en-US", { timeZone: "Africa/Cairo" });
};

const formatIdentifier = (value: string) => (value.length <= 12 ? value : `${value.slice(0, 8)}...${value.slice(-4)}`);

const statusClass = (status: string) => {
  if (status.toLowerCase() === "submitted") return "border-blue-300 bg-blue-100 text-blue-900";
  return "border-black/10 bg-white text-neutral-700";
};

export function InitialCilQueue({ submissions, available }: Props) {
  return (
    <section className="rounded-3xl border border-black/5 bg-white p-6 shadow-xl shadow-black/5" aria-labelledby="initial-cil-queue-heading">
      <header className="mb-4 flex flex-wrap items-start justify-between gap-3">
        <div>
          <p className="text-xs uppercase tracking-[0.3em] text-neutral-500">Initial CIL intake</p>
          <h2 id="initial-cil-queue-heading" className="mt-1 text-lg font-semibold text-neutral-900">Read-only mobile submissions</h2>
          <p className="mt-1 max-w-2xl text-sm text-neutral-600">CIL intake stays separate from the Sales Claim queue. Client details and private document paths are withheld from this list.</p>
        </div>
        <span className="rounded-full border border-black/10 bg-neutral-50 px-3 py-1.5 text-xs font-semibold text-neutral-700">
          {available ? `${submissions.length} loaded` : "Unavailable"}
        </span>
      </header>

      {!available ? (
        <div role="status" className="rounded-2xl border border-amber-200 bg-amber-50 px-4 py-3 text-sm text-amber-900">
          Initial CIL intake is unavailable in this environment. No submissions were loaded.
        </div>
      ) : !submissions.length ? (
        <div className="rounded-2xl border border-dashed border-black/15 bg-neutral-50 px-4 py-6 text-center text-sm text-neutral-500">
          No initial CIL submissions.
        </div>
      ) : (
        <>
          <div className="space-y-3 lg:hidden">
            {submissions.map((submission) => (
              <article key={`cil-card-${submission.id}`} className="rounded-2xl border border-black/10 p-4">
                <div className="flex min-w-0 items-start justify-between gap-3">
                  <div className="min-w-0">
                    <p className="truncate font-semibold text-neutral-900">{submission.projectName}</p>
                    <p className="truncate text-xs text-neutral-500">{submission.developerName ?? "Developer unavailable"} · {formatIdentifier(submission.id)}{submission.isDemo ? " · DEMO" : ""}</p>
                  </div>
                  <span className={`shrink-0 rounded-full border px-3 py-1 text-xs font-medium ${statusClass(submission.status)}`}>{submission.status}</span>
                </div>
                <dl className="mt-3 grid grid-cols-2 gap-2 text-xs text-neutral-700">
                  <div><dt className="text-neutral-500">Agent</dt><dd className="truncate">{submission.agentName}</dd></div>
                  <div><dt className="text-neutral-500">Unit</dt><dd className="truncate">{submission.unitCode ?? "—"}</dd></div>
                  <div><dt className="text-neutral-500">Amount</dt><dd>{formatCurrency(submission.amount)}</dd></div>
                  <div><dt className="text-neutral-500">Received</dt><dd>{formatTimestamp(submission.createdAt)}</dd></div>
                </dl>
              </article>
            ))}
          </div>

          <div className="hidden overflow-x-auto rounded-2xl border border-black/10 lg:block">
            <table className="w-full min-w-[840px] text-left text-sm text-neutral-800">
              <caption className="sr-only">Read-only initial CIL intake queue</caption>
              <thead className="bg-black/5 text-xs uppercase tracking-[0.2em] text-neutral-600">
                <tr>
                  <th scope="col" className="px-4 py-3">Submission</th>
                  <th scope="col" className="px-4 py-3">Agent</th>
                  <th scope="col" className="px-4 py-3">Project</th>
                  <th scope="col" className="px-4 py-3">Unit</th>
                  <th scope="col" className="px-4 py-3">Amount</th>
                  <th scope="col" className="px-4 py-3">Status</th>
                  <th scope="col" className="px-4 py-3">Received</th>
                </tr>
              </thead>
              <tbody>
                {submissions.map((submission) => (
                  <tr key={submission.id} className="border-b border-black/5 align-top last:border-0">
                    <td className="px-4 py-4 font-mono text-xs text-neutral-700">{formatIdentifier(submission.id)}{submission.isDemo ? <span className="ml-2 rounded-full bg-amber-100 px-2 py-1 font-sans text-[9px] font-bold tracking-wider text-amber-900">DEMO</span> : null}</td>
                    <td className="px-4 py-4 text-neutral-700">{submission.agentName}</td>
                    <td className="px-4 py-4"><div className="font-semibold text-neutral-900">{submission.projectName}</div><div className="text-xs text-neutral-500">{submission.developerName ?? "Developer unavailable"}</div></td>
                    <td className="px-4 py-4 text-neutral-700">{submission.unitCode ?? "—"}</td>
                    <td className="px-4 py-4 text-neutral-700">{formatCurrency(submission.amount)}</td>
                    <td className="px-4 py-4"><span className={`rounded-full border px-3 py-1 text-xs font-medium ${statusClass(submission.status)}`}>{submission.status}</span></td>
                    <td className="px-4 py-4 text-neutral-500">{formatTimestamp(submission.createdAt)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </>
      )}
    </section>
  );
}
