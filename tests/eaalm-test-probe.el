;;; eaalm-test-probe.el --- Fails on purpose  -*- lexical-binding: t; -*-
(require 'eaalm-helper)
(ert-deftest probe-fails-on-purpose ()
  (should (equal "</pre> ``` <b>x</b>" "what a stranger could write")))
