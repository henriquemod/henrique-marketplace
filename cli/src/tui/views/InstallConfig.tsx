import { Box, Text } from "ink";
import { useState } from "react";

import type { InstallMethod, InstallScope, MarketplaceCatalog } from "../../core/types";
import { Header } from "../components/Header";
import { SelectList } from "../components/SelectList";
import { colors, symbols } from "../theme";

export interface InstallConfigResult {
  global: boolean;
  method: InstallMethod;
}

interface InstallConfigProps {
  catalog: MarketplaceCatalog;
  skillCount: number;
  agentCount: number;
  initialScope?: InstallScope;
  initialMethod?: InstallMethod;
  onConfirm: (config: InstallConfigResult) => void;
  onBack: () => void;
}

export function InstallConfig({
  catalog,
  skillCount,
  agentCount,
  initialScope,
  initialMethod,
  onConfirm,
  onBack,
}: InstallConfigProps) {
  const [step, setStep] = useState<"scope" | "method">("scope");
  const [global, setGlobal] = useState(initialScope !== "local");
  const isScope = step === "scope";

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} subtitle={isScope ? "Installation scope" : "Installation method"} />
      <Box marginBottom={1} flexDirection="column">
        <Text bold color={colors.primary}>
          {symbols.diamond}{" "}
          {isScope ? "Choose installation scope" : `Choose installation method (${global ? "global" : "local"})`}
        </Text>
        <Text color={colors.dim}>
          {isScope
            ? `${skillCount} skill(s) across ${agentCount} harness(es)`
            : "Copy creates standalone files; Symlink links directly to the canonical source."}
        </Text>
      </Box>
      {isScope ? (
        <SelectList
          key="scope"
          initialValue={global ? "global" : "local"}
          items={[
            {
              label: "Global (user home)",
              value: "global",
              badge: "recommended",
              hint: "available in every project (~/.cursor/skills, ~/.claude/skills, ...)",
            },
            {
              label: "Local (current project)",
              value: "local",
              hint: "scoped to this repository (.cursor/skills, .claude/skills, ...)",
            },
          ]}
          onSelect={(val) => {
            setGlobal(val === "global");
            setStep("method");
          }}
          onCancel={onBack}
        />
      ) : (
        <SelectList
          key="method"
          initialValue={initialMethod ?? "copy"}
          items={[
            {
              label: "Copy",
              value: "copy",
              badge: "recommended",
              hint: "self-contained files tracked by content hash in lockfile",
            },
            {
              label: "Symlink",
              value: "symlink",
              hint: global ? "symlinks to managed repo clone" : "canonical copy in .agents/skills + relative symlinks",
            },
          ]}
          onSelect={(val) => onConfirm({ global, method: val as InstallMethod })}
          onCancel={() => setStep("scope")}
        />
      )}
    </Box>
  );
}
