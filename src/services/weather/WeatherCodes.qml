pragma Singleton

import QtQuick
import Quickshell

// WMO weather interpretation codes, as returned by Open-Meteo.
Singleton {
    function emoji(code, isDay) {
        const value = Number(code);

        switch (value) {
        case 0:                  return isDay ? "☀️" : "🌙";
        case 1:                  return isDay ? "🌤️" : "🌙";
        case 2:                  return isDay ? "⛅" : "☁️";
        case 3:                  return "☁️";
        case 45:
        case 48:                 return "🌫️";
        case 51:
        case 53:
        case 55:                 return "🌦️";
        case 56:
        case 57:
        case 61:
        case 63:
        case 65:                 return "🌧️";
        case 66:
        case 67:                 return "🌨️";
        case 71:
        case 73:
        case 75:
        case 77:                 return "🌨️";
        case 80:
        case 81:
        case 82:                 return "🌦️";
        case 85:
        case 86:                 return "🌨️";
        case 95:
        case 96:
        case 99:                 return "⛈️";
        default:                 return "❔";
        }
    }
}
