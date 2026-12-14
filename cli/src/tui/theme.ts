export const colors = {
  primary: "cyan",
  accent: "magenta",
  success: "green",
  warning: "yellow",
  error: "red",
  text: "white",
  dim: "gray",
  border: "gray",
} as const;

const PLUGIN_COLORS: Record<string, string> = {
  knowledgebase: "cyan",
  utils: "green",
  engineer: "yellow",
  tlc: "magenta",
};

const FALLBACK_COLORS = ["blue", "cyan", "green", "yellow", "magenta"] as const;

export function getPluginColor(pluginName: string): string {
  if (PLUGIN_COLORS[pluginName]) return PLUGIN_COLORS[pluginName];
  let hash = 0;
  for (let i = 0; i < pluginName.length; i++) {
    hash = (hash * 31 + pluginName.charCodeAt(i)) >>> 0;
  }
  return FALLBACK_COLORS[hash % FALLBACK_COLORS.length];
}

export const symbols = {
  diamond: "◆",
  pointer: "❯",
  radioOn: "◉",
  radioOff: "○",
  partial: "◐",
  check: "✓",
  cross: "✗",
  expanded: "▾",
  collapsed: "▸",
  arrow: "→",
  dot: "·",
  bullet: "•",
} as const;
