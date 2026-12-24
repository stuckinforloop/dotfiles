// Minimal footer: model │ effort │ context tokens │ context %.
// Keep the layout and thresholds equal to claude/statusline-command.sh.
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { truncateToWidth } from "@earendil-works/pi-tui";

const formatTokens = (n: number) =>
	n < 1000 ? `${n}` : `${(n / 1000).toFixed(1).replace(/\.0$/, "")}k`;

export default function (pi: ExtensionAPI) {
	pi.on("session_start", (_event, ctx) => {
		if (ctx.mode !== "tui") return;

		ctx.ui.setFooter((_tui, theme) => {
			// The footer renders on every frame, and getContextUsage() scans the
			// session. Its result changes only with the leaf or the model.
			let leaf: string | null | undefined;
			let model: typeof ctx.model;
			let usage: ReturnType<typeof ctx.getContextUsage>;

			return {
				invalidate() {
					leaf = undefined;
				},
				render(width: number): string[] {
					const currentLeaf = ctx.sessionManager.getLeafId();
					if (leaf === undefined || currentLeaf !== leaf || ctx.model !== model) {
						leaf = currentLeaf;
						model = ctx.model;
						usage = ctx.getContextUsage();
					}

					const parts = [theme.bold(theme.fg("accent", model?.name ?? "no model"))];
					if (model?.reasoning) parts.push(theme.fg("muted", pi.getThinkingLevel()));

					// Both are null after a compaction, until the next response.
					const tokens = usage?.tokens;
					const percent = usage?.percent;
					parts.push(theme.fg("muted", tokens == null ? "?" : formatTokens(tokens)));
					if (percent == null) {
						parts.push(theme.fg("muted", "?%"));
					} else {
						const p = Math.round(percent);
						parts.push(theme.fg(p >= 80 ? "error" : p >= 50 ? "warning" : "success", `${p}%`));
					}

					return [truncateToWidth(parts.join(theme.fg("dim", " │ ")), width)];
				},
			};
		});
	});
}
