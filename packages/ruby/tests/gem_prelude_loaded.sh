assert_equals 'Gem,ErrorHighlight,DidYouMean,SyntaxSuggest' "$(ruby -e 'puts [Gem,ErrorHighlight,DidYouMean,SyntaxSuggest].join(",")')"
assert_equals 'true' "$(ruby -e 'puts respond_to?(:gem, true)')"
