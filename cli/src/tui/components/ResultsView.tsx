import { Box, Text, useInput } from "ink";

import type { MarketplaceCatalog, SkillOperationResult } from "../../core/types";
import { colors, symbols } from "../theme";
import { FooterBar } from "./FooterBar";
import { Header } from "./Header";

interface ResultsViewProps {
  catalog: MarketplaceCatalog;
  title: string;
  skillResults?: SkillOperationResult[];
  logs?: string[];
  notes?: string[];
  onDone: () => void;
  onHome?: () => void;
}

export function ResultsView({ catalog, title, skillResults = [], logs = [], notes = [], onDone, onHome }: ResultsViewProps) {
  useInput((input, key) => {
    if (key.return || key.escape || input === "q") {
      onDone();
    } else if (input === "h" && onHome) {
      onHome();
    }
  });

  const succeeded = skillResults.filter((r) => r.success && !r.skipped);
  const skipped = skillResults.filter((r) => r.success && r.skipped);
  const failed = skillResults.filter((r) => !r.success);

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} subtitle={title} />
      <Box marginBottom={1}>
        <Text bold color={failed.length > 0 ? colors.warning : colors.success}>
          {failed.length > 0 ? symbols.cross : symbols.check} {title}
        </Text>
      </Box>

      {skillResults.length > 0 ? (
        <Box flexDirection="column" marginBottom={1}>
          <Text color={colors.dim}>
            {succeeded.length} updated/installed {symbols.dot} {skipped.length} unchanged {symbols.dot} {failed.length} failed
          </Text>
          <Box flexDirection="column" marginTop={1}>
            {skillResults.slice(0, 18).map((r, i) => (
              <Text key={`${r.skill}-${r.agent}-${i}`}>
                <Text color={r.success ? (r.skipped ? colors.dim : colors.success) : colors.error}>
                  {r.success ? symbols.check : symbols.cross}
                </Text>{" "}
                <Text bold>{r.skill}</Text> <Text color={colors.dim}>{symbols.arrow}</Text>{" "}
                <Text color={colors.primary}>{r.agentDisplayName}</Text>{" "}
                <Text color={colors.dim}>
                  ({r.global ? "global" : "local"}, {r.method}
                  {r.skipped ? ", already up to date" : ""}
                  {r.symlinkFailed ? ", symlink fallback to copy" : ""})
                </Text>
                {r.error ? <Text color={colors.error}> — {r.error}</Text> : null}
              </Text>
            ))}
            {skillResults.length > 18 ? (
              <Text color={colors.dim}>... and {skillResults.length - 18} more entries</Text>
            ) : null}
          </Box>
        </Box>
      ) : null}

      {logs.length > 0 ? (
        <Box flexDirection="column" marginBottom={1}>
          {logs.slice(0, 20).map((line, i) => (
            <Text key={i} color={colors.text}>
              {symbols.check} {line}
            </Text>
          ))}
        </Box>
      ) : null}

      {notes.length > 0 ? (
        <Box flexDirection="column" marginTop={1} borderStyle="round" borderColor={colors.warning} paddingX={1}>
          <Text bold color={colors.warning}>
            Next steps
          </Text>
          {notes.map((n, i) => (
            <Text key={i} color={colors.dim}>
              {symbols.bullet} {n}
            </Text>
          ))}
        </Box>
      ) : null}

      <FooterBar
        hints={[
          ...(onHome ? [{ key: "h", label: "main menu", color: colors.primary }] : []),
          { key: "enter / q", label: "exit", color: colors.success },
        ]}
      />
    </Box>
  );
}
