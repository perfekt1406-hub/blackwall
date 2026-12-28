import QtQuick
import Quickshell.Io
Process { id: p; signal got(string text); command: ["wl-paste", "--no-newline", "--type", "text"]; stdout: StdioCollector { onStreamFinished: if (text) p.got(text.slice(0, 100000)) } }
