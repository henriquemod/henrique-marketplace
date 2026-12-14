import { Box, Text, useInput } from "ink";
import { useState } from "react";

import { colors, symbols } from "../theme";
import { FooterBar } from "./FooterBar";

export interface SelectItem<T extends string> {
  label: string;
  value: T;
  hint?: string;
  badge?: string;
}

interface SelectListProps<T extends string> {
  items: SelectItem<T>[];
  onSelect: (value: T) => void;
  onCancel?: () => void;
  initialValue?: T;
}

export function SelectList<T extends string>({ items, onSelect, onCancel, initialValue }: SelectListProps<T>) {
  const startIdx = initialValue ? Math.max(0, items.findIndex((i) => i.value === initialValue)) : 0;
  const [cursor, setCursor] = useState(startIdx);

  useInput((input, key) => {
    if (key.upArrow || input === "k") {
      setCursor((prev) => (prev > 0 ? prev - 1 : items.length - 1));
    } else if (key.downArrow || input === "j") {
      setCursor((prev) => (prev < items.length - 1 ? prev + 1 : 0));
    } else if (key.return) {
      const item = items[cursor];
      if (item) onSelect(item.value);
    } else if (key.escape || input === "q") {
      onCancel?.();
    }
  });

  return (
    <Box flexDirection="column">
      {items.map((item, idx) => {
        const focused = idx === cursor;
        return (
          <Box key={item.value} flexDirection="column" marginBottom={item.hint ? 1 : 0}>
            <Box>
              <Text color={focused ? colors.primary : colors.dim}>{focused ? `${symbols.pointer} ` : "  "}</Text>
              <Text bold={focused} color={focused ? colors.primary : colors.text}>
                {item.label}
              </Text>
              {item.badge ? <Text color={colors.accent}> [{item.badge}]</Text> : null}
            </Box>
            {item.hint ? (
              <Box paddingLeft={2}>
                <Text color={colors.dim}>{item.hint}</Text>
              </Box>
            ) : null}
          </Box>
        );
      })}
      <FooterBar
        hints={[
          { key: "↑/↓", label: "move" },
          { key: "enter", label: "select", color: colors.success },
          ...(onCancel ? [{ key: "esc / q", label: "back", color: colors.warning }] : []),
        ]}
      />
    </Box>
  );
}
