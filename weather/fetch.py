import json
import urllib.request
import urllib.parse
params = dict(latitude=35.6892, longitude=51.3890, timezone='Asia/Tehran', forecast_days=3,
              current='temperature_2m,weather_code,is_day',
              daily='weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max')
try:
    with urllib.request.urlopen('https://api.open-meteo.com/v1/forecast?' + urllib.parse.urlencode(params), timeout=15) as response:
        data = json.load(response)
    assert isinstance(data['current']['temperature_2m'], (int, float))
    assert len(data['daily']['time']) == 3
    print(json.dumps(data))
except Exception:
    print(json.dumps({'error': 'Weather unavailable · tap to retry'}))
