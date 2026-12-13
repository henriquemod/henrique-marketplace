import { Box, Text, useInput, useStdout } from "ink";
import TextInput from "ink-text-input";
import { useMemo, useState } from "react";

import type { AgentId, MarketplaceCatalog, SkillInfo } from "../../core/types";
import { FooterBar } from "../components/FooterBar";
import { Header } from "../components/Header";
import { SkillDetailPanel } from "../components/SkillDetailPanel";
import { colors, symbols } from "../theme";

type RowItem =
  | { type: "header"; plugin: string; total: number; selectedCount: number; installedCount: number }
  | { type: "skill"; skill: SkillInfo };

interface SkillBrowserProps {
  catalog: MarketplaceCatalog;
  installedMap: Record<string, AgentId[]>;
  skills?: SkillInfo[];
  readOnly?: boolean;
  title?: string;
  onSubmit?: (selected: SkillInfo[]) => void;
  onBack: () => void;
}

export function SkillBrowser({
  catalog,
  installedMap,
  skills,
  readOnly = false,
  title = "Browse and select skills",
  onSubmit,
  onBack,
}: SkillBrowserProps) {
  const { stdout } = useStdout();
  const termCols = stdout?.columns ?? 110;
  const termRows = stdout?.rows ?? 36;
  const listLimit = Math.max(6, termRows - 16);

  const sourceSkills = skills || catalog.skillList;
  const [query, setQuery] = useState("");
  const [searching, setSearching] = useState(false);
  const [selected, setSelected] = useState<Set<string>>(() => new Set());
  const [expandedPlugins, setExpandedPlugins] = useState<Set<string>>(() => new Set([catalog.pluginList[0]?.name || ""]));
  const [cursor, setCursor] = useState(0);
  const [offset, setOffset] = useState(0);
  const [showDetail, setShowDetail] = useState(termCols >= 100);
  const [warn, setWarn] = useState(false);

  const filteredSkills = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return sourceSkills;
    return sourceSkills.filter(
      (s) =>
        s.name.toLowerCase().includes(q) ||
        s.plugin.toLowerCase().includes(q) ||
        s.category.toLowerCase().includes(q) ||
        s.description.toLowerCase().includes(q),
    );
  }, [sourceSkills, query]);

  const grouped = useMemo(() => {
    const map = new Map<string, SkillInfo[]>();
    for (const skill of filteredSkills) {
      const list = map.get(skill.plugin) || [];
      list.push(skill);
      map.set(skill.plugin, list);
    }
    return map;
  }, [filteredSkills]);

  const forceExpandAll = query.trim().length > 0;

  const rows = useMemo(() => {
    const out: RowItem[] = [];
    for (const [plugin, pluginSkills] of grouped.entries()) {
      const selectedCount = pluginSkills.filter((s) => selected.has(s.name)).length;
      const installedCount = pluginSkills.filter((s) => (installedMap[s.name] || []).length > 0).length;
      out.push({ type: "header", plugin, total: pluginSkills.length, selectedCount, installedCount });
      if (forceExpandAll || expandedPlugins.has(plugin)) {
        for (const skill of pluginSkills) {
          out.push({ type: "skill", skill });
        }
      }
    }
    return out;
  }, [grouped, selected, installedMap, forceExpandAll, expandedPlugins]);

  const clampedCursor = Math.min(cursor, Math.max(0, rows.length - 1));
  const activeRow = rows[clampedCursor];
  const focusedSkill = activeRow?.type === "skill" ? activeRow.skill : null;

  const moveCursor = (next: number) => {
    const bounded = Math.max(0, Math.min(rows.length - 1, next));
    setCursor(bounded);
    if (bounded < offset) setOffset(bounded);
    else if (bounded >= offset + listLimit) setOffset(bounded - listLimit + 1);
  };

  useInput((input, key) => {
    if (searching) {
      if (key.escape || key.return || key.downArrow) {
        setSearching(false);
        if (key.escape) setQuery("");
      }
      return;
    }

    if (input === "/") {
      setSearching(true);
      return;
    }

    if (key.upArrow || input === "k") {
      moveCursor(clampedCursor - 1);
    } else if (key.downArrow || input === "j") {
      moveCursor(clampedCursor + 1);
    } else if (key.rightArrow || input === "l") {
      if (activeRow?.type === "header") {
        const next = new Set(expandedPlugins);
        next.add(activeRow.plugin);
        setExpandedPlugins(next);
      } else {
        setShowDetail(true);
      }
    } else if (key.leftArrow || input === "h") {
      if (activeRow?.type === "header") {
        const next = new Set(expandedPlugins);
        next.delete(activeRow.plugin);
        setExpandedPlugins(next);
      } else if (activeRow?.type === "skill") {
        const headerIdx = rows.findIndex((r) => r.type === "header" && r.plugin === activeRow.skill.plugin);
        if (headerIdx >= 0) moveCursor(headerIdx);
      }
    } else if (key.tab) {
      setShowDetail((prev) => !prev);
    } else if (input === " " && !readOnly) {
      if (activeRow?.type === "header") {
        const pluginSkills = grouped.get(activeRow.plugin) || [];
        const allSelected = pluginSkills.every((s) => selected.has(s.name));
        const next = new Set(selected);
        for (const s of pluginSkills) {
          if (allSelected) next.delete(s.name);
          else next.add(s.name);
        }
        setSelected(next);
        setWarn(false);
      } else if (activeRow?.type === "skill") {
        const next = new Set(selected);
        if (next.has(activeRow.skill.name)) next.delete(activeRow.skill.name);
        else next.add(activeRow.skill.name);
        setSelected(next);
        setWarn(false);
      }
    } else if (key.ctrl && input === "a" && !readOnly) {
      const visibleNames = filteredSkills.map((s) => s.name);
      const allSelected = visibleNames.every((n) => selected.has(n));
      setSelected(allSelected ? new Set() : new Set(visibleNames));
      setWarn(false);
    } else if (key.return) {
      if (activeRow?.type === "header" && readOnly) {
        const next = new Set(expandedPlugins);
        if (next.has(activeRow.plugin)) next.delete(activeRow.plugin);
        else next.add(activeRow.plugin);
        setExpandedPlugins(next);
      } else if (activeRow?.type === "header" && selected.size === 0) {
        const next = new Set(expandedPlugins);
        if (next.has(activeRow.plugin)) next.delete(activeRow.plugin);
        else next.add(activeRow.plugin);
        setExpandedPlugins(next);
      } else if (!readOnly && onSubmit) {
        if (selected.size === 0) {
          setWarn(true);
          return;
        }
        onSubmit(sourceSkills.filter((s) => selected.has(s.name)));
      }
    } else if (key.escape || (readOnly && input === "q")) {
      if (query) {
        setQuery("");
        setCursor(0);
        setOffset(0);
      } else {
        onBack();
      }
    }
  });

  const visibleRows = rows.slice(offset, offset + listLimit);
  const detailWidth = showDetail ? Math.max(34, Math.floor(termCols * 0.38)) : 0;

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} subtitle={title} />

      <Box marginBottom={1} gap={1}>
        <Text bold color={searching ? colors.accent : colors.dim}>
          / Search:
        </Text>
        {searching ? (
          <TextInput value={query} onChange={(v) => { setQuery(v); setCursor(0); setOffset(0); }} placeholder="type skill, plugin, or keyword..." />
        ) : (
          <Text color={query ? colors.primary : colors.dim}>
            {query || "press / to filter skills"}
          </Text>
        )}
        <Text color={colors.dim}>
          ({filteredSkills.length} matching)
        </Text>
      </Box>

      <Box flexDirection="row" gap={2}>
        <Box flexDirection="column" flexGrow={1}>
          {rows.length === 0 ? (
            <Text color={colors.warning}>No skills match "{query}".</Text>
          ) : (
            visibleRows.map((row, idx) => {
              const absIdx = offset + idx;
              const focused = absIdx === clampedCursor;
              if (row.type === "header") {
                const expanded = forceExpandAll || expandedPlugins.has(row.plugin);
                return (
                  <Box key={`hdr-${row.plugin}`} gap={1}>
                    <Text color={focused ? colors.primary : colors.dim}>{focused ? symbols.pointer : " "}</Text>
                    <Text bold color={focused ? colors.primary : colors.accent}>
                      {expanded ? symbols.expanded : symbols.collapsed} {row.plugin}
                    </Text>
                    <Text color={colors.dim}>
                      ({row.total} skills
                      {row.selectedCount > 0 ? `, ${row.selectedCount} selected` : ""}
                      {row.installedCount > 0 ? `, ${row.installedCount} installed` : ""})
                    </Text>
                  </Box>
                );
              }
              const isChecked = selected.has(row.skill.name);
              const isInstalled = (installedMap[row.skill.name] || []).length > 0;
              return (
                <Box key={`sk-${row.skill.name}`} paddingLeft={2} gap={1}>
                  <Text color={focused ? colors.primary : colors.dim}>{focused ? symbols.pointer : " "}</Text>
                  {!readOnly ? (
                    <Text color={isChecked ? colors.success : colors.dim}>
                      {isChecked ? symbols.radioOn : symbols.radioOff}
                    </Text>
                  ) : null}
                  <Text bold={focused} color={focused ? colors.primary : isChecked ? colors.text : colors.dim}>
                    {row.skill.name}
                  </Text>
                  {isInstalled ? <Text color={colors.success}>{symbols.check}</Text> : null}
                </Box>
              );
            })
          )}
        </Box>

        {showDetail ? (
          <SkillDetailPanel
            skill={focusedSkill}
            installedAgents={focusedSkill ? installedMap[focusedSkill.name] || [] : []}
            width={detailWidth}
          />
        ) : null}
      </Box>

      {warn ? (
        <Box marginTop={1}>
          <Text color={colors.warning}>Press Space on at least one skill (or plugin header) to select it.</Text>
        </Box>
      ) : null}

      <FooterBar
        hints={[
          { key: "/", label: "search" },
          { key: "←/→", label: "fold" },
          { key: "tab", label: "details" },
          ...(!readOnly
            ? [
                { key: "space", label: "toggle" },
                { key: "ctrl+a", label: "all" },
                { key: "enter", label: "continue", color: colors.success },
              ]
            : []),
          { key: "esc", label: "back", color: colors.warning },
        ]}
        rightText={!readOnly ? `${selected.size} selected` : `${filteredSkills.length} skills`}
      />
    </Box>
  );
}
