"
I check the samples of every layout a user can choose (`sampleSmall`, `sampleMedium`, `sampleLarge`): each is laid out with a layout of its class, they grow with their size, and they can be laid out.
"
Class {
	#name : 'LmLayoutSamplesTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmLayoutSamplesTest >> sampleSelectors [

	^ #( #sampleSmall #sampleMedium #sampleLarge )
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testEverySampleUsesALayoutOfItsClass [

	LmLayout namedLayoutClasses do: [ :layoutClass |
		self sampleSelectors do: [ :selector | self assert: (layoutClass perform: selector) layout class identicalTo: layoutClass ] ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testGroupedClassesLeaveOutEmptyGroups [

	| graph |
	graph := LmLayout groupedClasses: {
		         ('Full' -> { Object }).
		         ('Empty' -> #(  )) }.
	self assert: (graph nodes collect: [ :each | each model ] as: Array) equals: {
		'Full'.
		Object }
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testOwnLargeSamplesCanBeLaidOut [

	LmLayout namedLayoutClasses
		select: [ :each | each class includesSelector: #sampleLarge ]
		thenDo: [ :layoutClass | self assert: layoutClass sampleLarge computeLayout extent > (0 @ 0) description: layoutClass name ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testSamplesGrowWithTheirSize [

	LmLayout namedLayoutClasses do: [ :layoutClass |
		| sizes |
		sizes := self sampleSelectors collect: [ :each | (layoutClass perform: each) nodes size ].
		self assert: sizes first < sizes second description: layoutClass name.
		self assert: sizes second < sizes third description: layoutClass name ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testSmallSamplesCanBeLaidOut [

	LmLayout namedLayoutClasses do: [ :layoutClass | self assert: layoutClass sampleSmall computeLayout extent > (0 @ 0) ]
]

{ #category : 'tests' }
LmLayoutSamplesTest >> testSugiyamaSamplesFollowTheBendsOfLongEdges [

	self assert: LmSugiyamaLayout sampleMedium router class identicalTo: LmPolylineRouter
]
