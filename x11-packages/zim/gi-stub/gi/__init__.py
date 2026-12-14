import sys
from unittest import mock

Gtk = mock.MagicMock()
Gtk.accelerator_parse.return_value = (0, 0)
sys.modules["gi.repository"] = mock.MagicMock(Gtk=Gtk)
require_version = mock.MagicMock()
