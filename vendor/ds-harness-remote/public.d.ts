import type { Context, Volatile } from '@deepseek-ai/cordis'

interface AcpCommand {
  enabled?: boolean
  command?: string
  args?: string[]
  cwd?: string
}

export interface Config {
  enabled?: boolean
  /** @deprecated Accepted for older profiles and ignored. */
  role?: 'host' | 'client' | 'both'
  serverUrl?: string
  deviceName?: string
  terminal?: { enabled?: boolean }
  hostControl?: { enabled?: boolean; paused?: boolean }
  loopback?: { ports?: number[] }
  forceRelay?: boolean
  logLevel?: 'debug' | 'info' | 'warn' | 'error'
  reconnect?: boolean | {
    initialDelayMs?: number
    maxDelayMs?: number
    /** How long a connection displaced by another instance waits before retrying. */
    replacedRetryMs?: number
    jitter?: number
  }
  /** Optional Codex domain carried by the existing authenticated Remote Plugin. */
  codex?: {
    enabled?: boolean
    binary?: string
    /** Expose Threads outside every Codex project through a "默认工作区" Workspace. */
    showUnprojectedSessions?: boolean
  }
  acp?: AcpCommand & {
    backends?: Array<AcpCommand & { id: string }>
    /** Single-backend settings from earlier profiles. */
    backend?: string
  }
}

export declare const name: 'ds-harness-remote'
export declare const Config: unknown
export declare function apply(ctx: Context, config?: Config | Volatile<Config>): void
export declare function runCli(args?: readonly string[]): Promise<number>
