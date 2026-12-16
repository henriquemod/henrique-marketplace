import { Box, Text, useInput } from "ink";
import { useState } from "react";

import { colors, symbols } from "../theme";
import { FooterBar } from "./FooterBar";

export interface MultiSelectItem<T extends string> {
  label: string;
  value: T;
  hint?: string;
  badge?: string;
  badgeColor?: string;
}

interface MultiSelectListProps<T extends string> {
  items: MultiSelectItem<T>[];
  initialSelected?: T[];
  resetValues?: T[];
  resetLabel?: string;
  onSubmit: (values: T[]) => void;
  onCancel?: () => void;
  onChange?: (values: T[]) => void;
  limit?: number;
  emptyWarning?: string;
}

export function MultiSelectList<T extends string>({
  items,
  initialSelected = [],
  resetValues,
  resetLabel = "reset",
  onSubmit,
  onCancel,
  onChange,
  limit = 14,
  emptyWarning = "Select at least one item with Space before pressing Enter.",
}: MultiSelectListProps<T>) {
  const [cursor, setCursor] = useState(0);
  const [offset, setOffset] = useState(0);
  const [selected, setSelected] = useState<Set<T>>(() => new Set(initialSelected));
  const [warn, setWarn] = useState(false);

  const emitChange = (next: Set<T>) => {
    setSelected(next);
    onChange?.(Array.from(next));
  };

  useInput((input, key) => {
    if (key.upArrow || input === "k") {
      setCursor((prev) => {
        const next = Math.max(0, prev - 1);
        if (next < offset) setOffset(next);
        return next;
      });
    } else if (key.downArrow || input === "j") {
      setCursor((prev) => {
        const next = Math.min(items.length - 1, prev + 1);
        if (next >= offset + limit) setOffset(next - limit + 1);
        return next;
      });
    } else if (input === " ") {
      const item = items[cursor];
      if (!item) return;
      const next = new Set(selected);
      if (next.has(item.value)) next.delete(item.value);
      else next.add(item.value);
      setWarn(false);
      emitChange(next);
    } else if (key.ctrl && input === "a") {
      const next = selected.size === items.length ? new Set<T>() : new Set(items.map((i) => i.value));
      setWarn(false);
      emitChange(next);
    } else if (input === "r" && resetValues && resetValues.length > 0) {
      setWarn(false);
      emitChange(new Set(resetValues));
    } else if (key.return) {
      if (selected.size === 0) {
        setWarn(true);
        return;
      }
      onSubmit(items.filter((i) => selected.has(i.value)).map((i) => i.value));
    } else if (key.escape) {
      onCancel?.();
    }
  });

  const visible = items.slice(offset, offset + limit);

  return (
    <Box flexDirection="column">
      {offset > 0 ? <Text color={colors.dim}>  ↑ {offset} more above</Text> : null}
      {visible.map((item, i) => {
        const idx = offset + i;
        const focused = idx === cursor;
        const checked = selected.has(item.value);
        return (
          <Box key={item.value}>
            <Text color={focused ? colors.primary : colors.dim}>{focused ? `${symbols.pointer} ` : "  "}</Text>
            <Text color={checked ? colors.success : colors.dim}>{checked ? `${symbols.radioOn} ` : `${symbols.radioOff} `}</Text>
            <Text bold={focused} color={focused ? colors.primary : checked ? colors.text : colors.dim}>
              {item.label}
            </Text>
            {item.badge ? <Text color={item.badgeColor || colors.success}>  {item.badge}</Text> : null}
            {item.hint ? <Text color={colors.dim}>  ({item.hint})</Text> : null}
          </Box>
        );
      })}
      {offset + limit < items.length ? (
        <Text color={colors.dim}>  ↓ {items.length - offset - limit} more below</Text>
      ) : null}
      {warn ? (
        <Box marginTop={1}>
          <Text color={colors.warning}>{emptyWarning}</Text>
        </Box>
      ) : null}
      <FooterBar
        hints={[
          { key: "↑/↓", label: "move" },
          { key: "space", label: "toggle" },
          { key: "ctrl+a", label: "all" },
          ...(resetValues && resetValues.length > 0 ? [{ key: "r", label: resetLabel }] : []),
          { key: "enter", label: "confirm", color: colors.success },
          ...(onCancel ? [{ key: "esc", label: "back", color: colors.warning }] : []),
        ]}
        rightText={`${selected.size}/${items.length} selected`}
      />
    </Box>
  );
}
