import { Box, Text } from "ink";

import { colors } from "../theme";

export interface FooterHint {
  key: string;
  label: string;
  color?: string;
}

interface FooterBarProps {
  hints: FooterHint[];
  rightText?: string;
}

export function FooterBar({ hints, rightText }: FooterBarProps) {
  return (
    <Box
      marginTop={1}
      borderStyle="single"
      borderTop={true}
      borderBottom={false}
      borderLeft={false}
      borderRight={false}
      borderColor={colors.border}
      paddingTop={0}
      justifyContent="space-between"
    >
      <Box columnGap={2} rowGap={0} flexWrap="wrap">
        {hints.map((h) => (
          <Text key={`${h.key}-${h.label}`}>
            <Text bold color={h.color || colors.primary}>
              {h.key}
            </Text>
            <Text color={colors.dim}> {h.label}</Text>
          </Text>
        ))}
      </Box>
      {rightText ? (
        <Box flexShrink={0} marginLeft={2}>
          <Text color={colors.dim}>{rightText}</Text>
        </Box>
      ) : null}
    </Box>
  );
}
