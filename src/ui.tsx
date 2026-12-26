import { createContext, useContext, type ReactNode } from 'react'
import { GlassButton } from '@/components/liquid-glass/glass-button'
import { GlassDialog, GlassDialogContent, GlassDialogTitle } from '@/components/liquid-glass/glass-dialog'

export const Glass = createContext(true)

export function Btn({ className, onClick, children }: { className: string; onClick: () => void; children: ReactNode }) {
  return useContext(Glass)
    ? <GlassButton type="button" onClick={onClick} className={`h-auto! w-full whitespace-normal! rounded-2xl! py-3! font-bold ${className.includes(' active') ? 'ring-2 ring-slate-900' : ''}`}>{children}</GlassButton>
    : <button type="button" className={className} onClick={onClick}>{children}</button>
}

export function Modal({ open, close, title, label, children }: { open: boolean; close: () => void; title: string; label: string; children: ReactNode }) {
  const body = <>{children}<button type="button" className="modal-close-btn mt-2" onClick={close}>{label}</button></>
  if (useContext(Glass))
    return (
      <GlassDialog open={open} onOpenChange={(o: boolean) => !o && close()}>
        <GlassDialogContent>
          <GlassDialogTitle>{title}</GlassDialogTitle>
          <div className="w-full max-h-[75dvh] overflow-y-auto text-center">{body}</div>
        </GlassDialogContent>
      </GlassDialog>
    )
  return (
    <div className={`modal-overlay ${open ? 'active' : ''}`} inert={!open} onClick={close}>
      <div className="modal-card" onClick={e => e.stopPropagation()}><div className="modal-title">{title}</div>{body}</div>
    </div>
  )
}
