import { Box, Text, useInput, useStdout } from "ink";
import TextInput from "ink-text-input";
import { useMemo, useState } from "react";

import type { AgentId, MarketplaceCatalog, SkillInfo } from "../../core/types";
import { FooterBar } from "../components/FooterBar";
import { Header } from "../components/Header";
import { type CategorySummary, SkillDetailPanel } from "../components/SkillDetailPanel";
import { colors, getPluginColor, symbols } from "../theme";

type RowItem =
  | { type: "header"; group: CategorySummary }
  | { type: "skill"; skill: SkillInfo; groupKey: string };

interface SkillBrowserProps {
  catalog: MarketplaceCatalog;
  installedMap: Record<string, AgentId[]>;
  skills?: SkillInfo[];
  readOnly?: boolean;
  title?: string;
  onSubmit?: (selected: SkillInfo[]) => void;
  onBack: () => void;
}

function formatCategoryLabel(
  categoryKey: string,
  pluginName: string,
  activePluginTab: string,
  pluginHasSubcategories: boolean,
): string {
  if (categoryKey === pluginName) {
    if (pluginHasSubcategories) {
      return activePluginTab === "all" ? `${pluginName} / core` : "core";
    }
    return pluginName;
  }
  const sub = categoryKey.startsWith(`${pluginName}/`) ? categoryKey.slice(pluginName.length + 1) : categoryKey;
  return activePluginTab === "all" ? `${pluginName} / ${sub}` : sub;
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
  const listLimit = Math.max(6, termRows - 19);

  const sourceSkills = skills || catalog.skillList;

  // Preserve catalog plugin order, only showing plugins that exist in sourceSkills
  const pluginTabs = useMemo(() => {
    const present = new Set(sourceSkills.map((s) => s.plugin));
    const ordered = catalog.pluginList.map((p) => p.name).filter((name) => present.has(name));
    for (const name of present) {
      if (!ordered.includes(name)) ordered.push(name);
    }
    return ["all", ...ordered];
  }, [catalog.pluginList, sourceSkills]);

  const pluginOrder = useMemo(() => {
    const map = new Map<string, number>();
    pluginTabs.forEach((name, idx) => map.set(name, idx));
    return map;
  }, [pluginTabs]);

  const [activePluginTab, setActivePluginTab] = useState<string>("all");
  const [query, setQuery] = useState("");
  const [searching, setSearching] = useState(false);
  const [selected, setSelected] = useState<Set<string>>(() => new Set());
  const [expandedGroups, setExpandedGroups] = useState<Set<string>>(() => new Set());
  const [cursor, setCursor] = useState(0);
  const [offset, setOffset] = useState(0);
  const [showDetail, setShowDetail] = useState(termCols >= 96);
  const [warn, setWarn] = useState(false);

  const tabFilteredSkills = useMemo(() => {
    if (activePluginTab === "all") return sourceSkills;
    return sourceSkills.filter((s) => s.plugin === activePluginTab);
  }, [sourceSkills, activePluginTab]);

  const filteredSkills = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return tabFilteredSkills;
    return tabFilteredSkills.filter(
      (s) =>
        s.name.toLowerCase().includes(q) ||
        s.plugin.toLowerCase().includes(q) ||
        s.category.toLowerCase().includes(q) ||
        s.description.toLowerCase().includes(q),
    );
  }, [tabFilteredSkills, query]);

  const groups = useMemo<CategorySummary[]>(() => {
    const map = new Map<string, SkillInfo[]>();
    for (const skill of filteredSkills) {
      const key = skill.category || skill.plugin;
      const list = map.get(key) || [];
      list.push(skill);
      map.set(key, list);
    }

    const pluginsWithSubcats = new Set<string>();
    for (const key of map.keys()) {
      const idx = key.indexOf("/");
      if (idx > 0) pluginsWithSubcats.add(key.slice(0, idx));
    }

    const entries = Array.from(map.entries()).map(([key, groupSkills]) => {
      const plugin = groupSkills[0].plugin;
      const sortedSkills = [...groupSkills].sort((a, b) => a.name.localeCompare(b.name));
      const selectedCount = sortedSkills.filter((s) => selected.has(s.name)).length;
      const installedCount = sortedSkills.filter((s) => (installedMap[s.name] || []).length > 0).length;
      return {
        key,
        plugin,
        label: formatCategoryLabel(key, plugin, activePluginTab, pluginsWithSubcats.has(plugin)),
        skills: sortedSkills,
        selectedCount,
        installedCount,
        pluginInfo: catalog.plugins[plugin],
      };
    });

    entries.sort((a, b) => {
      const pa = pluginOrder.get(a.plugin) ?? 999;
      const pb = pluginOrder.get(b.plugin) ?? 999;
      if (pa !== pb) return pa - pb;
      // Put bare plugin root (e.g. knowledgebase / oracle) first within its plugin
      const aIsRoot = a.key === a.plugin ? 0 : 1;
      const bIsRoot = b.key === b.plugin ? 0 : 1;
      if (aIsRoot !== bIsRoot) return aIsRoot - bIsRoot;
      return a.key.localeCompare(b.key);
    });

    return entries;
  }, [filteredSkills, selected, installedMap, activePluginTab, catalog.plugins, pluginOrder]);

  // Auto-expand when searching, or when a plugin tab has only one category (e.g. utils or engineer)
  const forceExpandAll = query.trim().length > 0 || (activePluginTab !== "all" && groups.length === 1);

  const rows = useMemo<RowItem[]>(() => {
    const out: RowItem[] = [];
    for (const group of groups) {
      out.push({ type: "header", group });
      if (forceExpandAll || expandedGroups.has(group.key)) {
        for (const skill of group.skills) {
          out.push({ type: "skill", skill, groupKey: group.key });
        }
      }
    }
    return out;
  }, [groups, forceExpandAll, expandedGroups]);

  const clampedCursor = Math.min(cursor, Math.max(0, rows.length - 1));
  const clampedOffset = Math.min(offset, Math.max(0, rows.length - listLimit));
  const activeRow = rows[clampedCursor];
  const focusedSkill = activeRow?.type === "skill" ? activeRow.skill : null;
  const focusedCategory = activeRow?.type === "header" ? activeRow.group : null;

  const moveCursor = (next: number) => {
    const bounded = Math.max(0, Math.min(rows.length - 1, next));
    setCursor(bounded);
    if (bounded < clampedOffset) setOffset(bounded);
    else if (bounded >= clampedOffset + listLimit) setOffset(bounded - listLimit + 1);
  };

  const switchPluginTab = (tab: string) => {
    if (tab === activePluginTab) return;
    setActivePluginTab(tab);
    setCursor(0);
    setOffset(0);
  };

  const toggleGroupExpand = (key: string) => {
    setExpandedGroups((prev) => {
      const next = new Set(prev);
      if (next.has(key)) next.delete(key);
      else next.add(key);
      return next;
    });
  };

  const allGroupsExpanded = groups.length > 0 && groups.every((g) => expandedGroups.has(g.key));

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

    if (input === "[" || input === "]") {
      const idx = pluginTabs.indexOf(activePluginTab);
      const delta = input === "]" ? 1 : -1;
      const nextIdx = (idx + delta + pluginTabs.length) % pluginTabs.length;
      switchPluginTab(pluginTabs[nextIdx]);
      return;
    }

    if (/^[1-9]$/.test(input)) {
      const tabIdx = Number(input) - 1;
      if (tabIdx < pluginTabs.length) {
        switchPluginTab(pluginTabs[tabIdx]);
        return;
      }
    }

    if (input === "e") {
      if (allGroupsExpanded) {
        setExpandedGroups(new Set());
      } else {
        setExpandedGroups(new Set(groups.map((g) => g.key)));
      }
      return;
    }

    if (key.upArrow || input === "k") {
      moveCursor(clampedCursor - 1);
    } else if (key.downArrow || input === "j") {
      moveCursor(clampedCursor + 1);
    } else if (key.rightArrow || input === "l") {
      if (activeRow?.type === "header") {
        setExpandedGroups((prev) => new Set(prev).add(activeRow.group.key));
      } else {
        setShowDetail(true);
      }
    } else if (key.leftArrow || input === "h") {
      if (activeRow?.type === "header") {
        setExpandedGroups((prev) => {
          const next = new Set(prev);
          next.delete(activeRow.group.key);
          return next;
        });
      } else if (activeRow?.type === "skill") {
        const headerIdx = rows.findIndex((r) => r.type === "header" && r.group.key === activeRow.groupKey);
        if (headerIdx >= 0) moveCursor(headerIdx);
      }
    } else if (key.tab) {
      setShowDetail((prev) => !prev);
    } else if (input === " ") {
      if (readOnly) {
        if (activeRow?.type === "header") toggleGroupExpand(activeRow.group.key);
        return;
      }
      if (activeRow?.type === "header") {
        const groupSkills = activeRow.group.skills;
        const allSelected = groupSkills.every((s) => selected.has(s.name));
        const next = new Set(selected);
        for (const s of groupSkills) {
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
      const allVisibleSelected = visibleNames.length > 0 && visibleNames.every((n) => selected.has(n));
      const next = new Set(selected);
      for (const name of visibleNames) {
        if (allVisibleSelected) next.delete(name);
        else next.add(name);
      }
      setSelected(next);
      setWarn(false);
    } else if (key.return) {
      if (activeRow?.type === "header" && (readOnly || selected.size === 0)) {
        toggleGroupExpand(activeRow.group.key);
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

  const visibleRows = rows.slice(clampedOffset, clampedOffset + listLimit);
  const detailWidth = showDetail ? Math.max(34, Math.floor(termCols * 0.38)) : 0;

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} subtitle={title} />

      <Box marginBottom={1} columnGap={1} rowGap={0} flexWrap="wrap">
        {pluginTabs.map((tab, idx) => {
          const isActive = tab === activePluginTab;
          const tabSkills = tab === "all" ? sourceSkills : sourceSkills.filter((s) => s.plugin === tab);
          const tabSelected = tabSkills.filter((s) => selected.has(s.name)).length;
          const tabColor = tab === "all" ? colors.primary : getPluginColor(tab);
          const label = tab === "all" ? "All" : tab;
          const countLabel = !readOnly && tabSelected > 0 ? `${tabSelected}/${tabSkills.length}` : `${tabSkills.length}`;
          return (
            <Text key={tab} bold={isActive} color={isActive ? tabColor : colors.dim}>
              {isActive ? `[${idx + 1}:${label} (${countLabel})]` : `${idx + 1}:${label} (${countLabel})`}
            </Text>
          );
        })}
      </Box>

      <Box marginBottom={1} gap={1}>
        <Text bold color={searching ? colors.accent : colors.dim}>
          / Search:
        </Text>
        {searching ? (
          <TextInput
            value={query}
            onChange={(v) => {
              setQuery(v);
              setCursor(0);
              setOffset(0);
            }}
            placeholder="type skill, plugin, category, or keyword..."
          />
        ) : (
          <Text color={query ? colors.primary : colors.dim}>
            {query || "press / to filter skills"}
          </Text>
        )}
        <Text color={colors.dim}>
          ({filteredSkills.length} skills in {groups.length} {groups.length === 1 ? "category" : "categories"})
        </Text>
      </Box>

      <Box flexDirection="row" gap={2}>
        <Box flexDirection="column" flexGrow={1}>
          {clampedOffset > 0 ? (
            <Text color={colors.dim}>  ↑ {clampedOffset} more above</Text>
          ) : null}

          {rows.length === 0 ? (
            <Text color={colors.warning}>No skills match "{query}".</Text>
          ) : (
            visibleRows.map((row, idx) => {
              const absIdx = clampedOffset + idx;
              const focused = absIdx === clampedCursor;
              if (row.type === "header") {
                const { group } = row;
                const expanded = forceExpandAll || expandedGroups.has(group.key);
                const pluginColor = getPluginColor(group.plugin);
                const allGroupSelected = group.skills.length > 0 && group.selectedCount === group.skills.length;
                const someGroupSelected = group.selectedCount > 0 && !allGroupSelected;
                const checkSymbol = allGroupSelected
                  ? symbols.radioOn
                  : someGroupSelected
                    ? symbols.partial
                    : symbols.radioOff;
                const checkColor = allGroupSelected
                  ? colors.success
                  : someGroupSelected
                    ? colors.warning
                    : colors.dim;

                return (
                  <Box key={`hdr-${group.key}`} gap={1}>
                    <Text color={focused ? colors.primary : colors.dim}>{focused ? symbols.pointer : " "}</Text>
                    {!readOnly ? <Text color={checkColor}>{checkSymbol}</Text> : null}
                    <Text bold color={focused ? colors.primary : pluginColor}>
                      {expanded ? symbols.expanded : symbols.collapsed} {group.label}
                    </Text>
                    <Text color={group.installedCount > 0 ? colors.success : colors.dim}>
                      [{group.installedCount}/{group.skills.length}]
                    </Text>
                    {!readOnly && group.selectedCount > 0 ? (
                      <Text color={colors.warning}>({group.selectedCount} selected)</Text>
                    ) : null}
                  </Box>
                );
              }
              const isChecked = selected.has(row.skill.name);
              const isInstalled = (installedMap[row.skill.name] || []).length > 0;
              return (
                <Box key={`sk-${row.skill.name}`} paddingLeft={3} gap={1}>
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

          {clampedOffset + listLimit < rows.length ? (
            <Text color={colors.dim}>  ↓ {rows.length - clampedOffset - listLimit} more below</Text>
          ) : null}
        </Box>

        {showDetail ? (
          <SkillDetailPanel
            skill={focusedSkill}
            category={focusedCategory}
            installedAgents={focusedSkill ? installedMap[focusedSkill.name] || [] : []}
            width={detailWidth}
          />
        ) : null}
      </Box>

      {warn ? (
        <Box marginTop={1}>
          <Text color={colors.warning}>Press Space on a category or skill (or Ctrl+A for all) before continuing.</Text>
        </Box>
      ) : null}

      <FooterBar
        hints={[
          { key: `1-${pluginTabs.length}/[/]`, label: "plugin" },
          { key: "/", label: "search" },
          { key: "←/→", label: "fold" },
          { key: "e", label: allGroupsExpanded ? "collapse all" : "expand all" },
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
        rightText={!readOnly ? `${selected.size}/${sourceSkills.length} selected` : `${filteredSkills.length} skills`}
      />
    </Box>
  );
}
