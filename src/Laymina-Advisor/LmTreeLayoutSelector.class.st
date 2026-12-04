"
I bid `LmTreeLayout`: fit 0.8 for a forest whose leaves are less than four fifths of the nodes, 0.6 for another forest, nothing for a graph with a cycle. My cost is the nodes times the depth. See `LmLayoutSelector` for what selectors share and how fits compare.

## Examples

```
LmTreeLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmTreeLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'bidding' }
LmTreeLayoutSelector >> bidOn: aBasket [

	| profile |
	profile := aBasket profile.
	profile isForest ifFalse: [ ^ self ].
	profile leafRatio >= 0.8
		ifTrue: [ self bid: 0.6 because: 'a forest, but mostly leaves: balloons are more compact' on: aBasket ]
		ifFalse: [ self bid: 0.8 because: 'a forest with deep branches: levels show the depth' on: aBasket ]
]

{ #category : 'bidding' }
LmTreeLayoutSelector >> costFor: aProfile [
	"The nodes times the depth: contours are compared level by level."

	^ aProfile size * (aProfile depth max: 1)
]

{ #category : 'accessing' }
LmTreeLayoutSelector >> name [

	^ #tree
]

{ #category : 'accessing' }
LmTreeLayoutSelector >> newLayout [

	^ LmTreeLayout new
]
