"
I propose `LmForceLayout`: score 0.95 from 1000 nodes, the only layout here that scales; 0.4 above 300 nodes, too many for stress; 0.3 otherwise. See `LmLayoutSelector` for what selectors share and how scores compare.

## Examples

```
LmForceLayoutSelector instanceDefault
```
"
Class {
	#name : 'LmForceLayoutSelector',
	#superclass : 'LmLayoutSelector',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'accessing' }
LmForceLayoutSelector >> name [

	^ #force
]

{ #category : 'accessing' }
LmForceLayoutSelector >> newLayout [

	^ LmForceLayout new
]

{ #category : 'proposing' }
LmForceLayoutSelector >> proposalsFor: aProfile [

	aProfile size >= 1000 ifTrue: [ ^ self propose: 0.95 because: '1000 nodes or more: the only layout here that scales' ].
	aProfile size > 300 ifTrue: [ ^ self propose: 0.4 because: 'more than 300 nodes: too many for stress' ].
	^ self propose: 0.3 because: 'fits any graph, less regular than stress'
]
