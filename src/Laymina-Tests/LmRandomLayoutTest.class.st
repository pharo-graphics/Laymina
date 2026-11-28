Class {
	#name : 'LmRandomLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmRandomLayoutTest >> centersOf: aLevel placedBy: aLayout [

	| placement |
	placement := aLayout place: aLevel.
	^ aLevel nodes collect: [ :each | placement centerOf: each ]
]

{ #category : 'private' }
LmRandomLayoutTest >> level: aCount [

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	^ LmLevel childrenOf: graph
]

{ #category : 'tests' }
LmRandomLayoutTest >> testCentersFallInASquareGrowingWithTheSpacing [

	| level side centers |
	level := self level: 9.
	side := 3 * (100 + (2 * (10 @ 10) r)).
	centers := self centersOf: level placedBy: (LmRandomLayout new
		            spacing: 100;
		            yourself).
	self assert: (centers allSatisfy: [ :each | (each x between: 0 and: side) and: [ each y between: 0 and: side ] ]).
	self assert: (centers anySatisfy: [ :each | each x > (side / 2) ])
]

{ #category : 'tests' }
LmRandomLayoutTest >> testOtherSeedGivesAnotherPlacement [

	| level |
	level := self level: 5.
	self deny: (self centersOf: level placedBy: LmRandomLayout new) equals: (self centersOf: level placedBy: (LmRandomLayout new
		  seed: 7;
		  yourself))
]

{ #category : 'tests' }
LmRandomLayoutTest >> testRandomReplacesTheSeededGenerator [

	| level layout |
	level := self level: 5.
	layout := LmRandomLayout new random: (Random seed: 7).
	self deny: (self centersOf: level placedBy: layout) equals: (self centersOf: level placedBy: layout)
]

{ #category : 'tests' }
LmRandomLayoutTest >> testSameSeedGivesTheSamePlacement [

	| level |
	level := self level: 5.
	self assert: (self centersOf: level placedBy: LmRandomLayout new) equals: (self centersOf: level placedBy: LmRandomLayout new)
]
