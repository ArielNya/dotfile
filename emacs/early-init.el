;;; early-init.el -*- lexical-binding: t -*-
;; Set before the first frame is drawn so the bars never flash.
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)
(setq inhibit-startup-screen t)
;; Packages' own compile warnings aren't actionable here; keep them out of the way.
(setq native-comp-async-report-warnings-errors 'silent
      byte-compile-warnings nil)
