import { useEffect } from 'react'
import { createPortal } from 'react-dom'

// Lớp nền mờ cho popup: render thẳng vào <body> (portal) để luôn phủ trên header/sidebar cố định,
// khóa cuộn trang phía sau, đóng bằng phím Esc hoặc bấm ra ngoài popup.
export default function ModalOverlay({ children, onClose, isOpen = true }) {
  useEffect(() => {
    if (!isOpen) return
    const prevOverflow = document.body.style.overflow
    document.body.style.overflow = 'hidden'
    const onKey = (e) => {
      if (e.key === 'Escape') onClose?.()
    }
    window.addEventListener('keydown', onKey)
    return () => {
      document.body.style.overflow = prevOverflow
      window.removeEventListener('keydown', onKey)
    }
  }, [onClose, isOpen])

  if (!isOpen) return null

  return createPortal(
    <div
      className="fixed inset-0 z-[100] flex justify-center overflow-y-auto bg-slate-900/50 p-4"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) onClose?.()
      }}
    >
      <div
        className="my-auto w-full flex justify-center"
        onMouseDown={(e) => {
          if (e.target === e.currentTarget) onClose?.()
        }}
      >
        {children}
      </div>
    </div>,
    document.body
  )
}
