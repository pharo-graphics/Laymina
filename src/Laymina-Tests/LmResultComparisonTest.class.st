Class {
	#name : 'LmResultComparisonTest',
	#superclass : 'TestCase',
	#instVars : [
		'graph'
	],
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'running' }
LmResultComparisonTest >> setUp [

	super setUp.
	graph := LmSugiyamaLayout sampleCompactLayers graph
]

{ #category : 'tests' }
LmResultComparisonTest >> testAResultComparedWithItselfTiesOnEveryMeasure [

	| result comparison |
	result := graph computeLayout.
	comparison := LmResultComparison of: result and: result.
	comparison measures do: [ :each | self assert: (comparison winnerOf: each) equals: #tie ].
	self assert: (comparison winsOf: #first) equals: 0.
	self assert: (comparison winsOf: #second) equals: 0
]

{ #category : 'tests' }
LmResultComparisonTest >> testSummaryNamesEachMeasureAndItsWinner [

	| result summary |
	result := graph computeLayout.
	summary := (LmResultComparison of: result and: result) summary.
	self assert: (summary beginsWith: 'crossings ').
	self assert: (summary includesSubstring: 'edge length ').
	self assert: (summary includesSubstring: '(tie)')
]

{ #category : 'tests' }
LmResultComparisonTest >> testTheLowerValueWins [

	| sugiyama circle comparison |
	sugiyama := graph computeLayout.
	graph layout: LmCircleLayout new.
	circle := graph computeLayout.
	comparison := LmResultComparison of: sugiyama and: circle.
	self assert: (comparison firstValueOf: #bends) equals: sugiyama metrics bends.
	self assert: (comparison secondValueOf: #area) equals: circle metrics area.
	self assert: (comparison winnerOf: #bends) equals: #second.
	self assert: ((LmResultComparison of: circle and: sugiyama) winnerOf: #bends) equals: #first
]
